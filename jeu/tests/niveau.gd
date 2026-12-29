# A level made from a file: the ball never leaves the floor by itself, on the flat, in turns, on slopes, through forks. A fall brings it back to the last relay.
# godot --headless --path jeu --fixed-fps 60 res://tests/niveau.tscn
extends Node3D

const EXAMPLE := "res://parcours/exemple.json"
const LEVELS_DIR := "res://niveaux"
const SPEEDS_MPS: Array[float] = [5.0, 8.0, 12.0]
const SIDES: Array[float] = [-0.8, 0.0, 0.8]  # of the way from the middle to where the ball touches the edge
const GRAZING_DEG: Array[float] = [3.0, 8.0, 20.0, 45.0]
const HIGHEST_M := 0.005
const AFTER_JUMP_M := 8.0  # the landing bounces
const SETTLE_TICKS := 60
const LONGEST_S := 60.0
const PLACE_M := 0.05

var _game: Node3D
var _ball: RigidBody3D
var _failures := PackedStringArray()


func _ready() -> void:
	for file in DirAccess.get_files_at(LEVELS_DIR):
		if file.ends_with(".json"):
			_check("%s se charge" % file, Level.open(LEVELS_DIR.path_join(file)).problems.is_empty())
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = EXAMPLE
	add_child(_game)
	_ball = _game.get_node("Bille")
	_game.level.get_node("Blocs").free()  # only the floor is measured
	_game.level.get_node("Mat").free()
	_game.set_physics_process(false)  # the finish would hold the ball
	for road: LevelRoad in _game.level.roads:
		for speed in SPEEDS_MPS:
			for side in SIDES:
				await _follow(road, speed, side)
	for speed in SPEEDS_MPS:
		await _graze(speed)
	_game.set_physics_process(true)
	await _fall()
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)


## Along the whole road, at a steady speed. Slow balls stop at the first hole.
func _follow(road: LevelRoad, speed: float, side: float) -> void:
	var at_m := 1.0
	var highest := 0.0
	var highest_at_m := 0.0
	var ignored_until_m := 0.0
	await _put(_get_place(road, at_m, side), 0.0)
	var end_m: float = road.points[-1].at_m - 1.0
	for tick in int(LONGEST_S * Engine.physics_ticks_per_second):
		var slice := _get_slice(road, at_m)
		if not slice.has_floor:
			if speed < SPEEDS_MPS[-1]:
				break
			ignored_until_m = at_m + AFTER_JUMP_M
		var way := _get_place(road, at_m + 0.5, side) - _ball.global_position
		way.y = 0.0
		way = way.normalized() * speed
		_ball.linear_velocity = Vector3(way.x, _ball.linear_velocity.y, way.z)
		await get_tree().physics_frame
		at_m = _advance(road, at_m)
		if at_m >= end_m:
			break
		var gap := _get_gap()
		if at_m > ignored_until_m and _get_slice(road, at_m).has_floor and gap > highest:
			highest = gap
			highest_at_m = at_m
	print("MESURE %s, %.0f m/s, côté %+.1f : %.1f mm au-dessus du sol au plus, à %.1f m ; arrêt à %.1f m" % [road.name, speed, side, highest * 1000.0, highest_at_m, at_m])
	if highest > HIGHEST_M:
		_failures.append("%s, %.0f m/s, côté %+.1f : la bille quitte le sol de %.0f mm à %.1f m" % [road.name, speed, side, highest * 1000.0, highest_at_m])
	if speed == SPEEDS_MPS[-1] and at_m < end_m:
		_failures.append("%s, côté %+.1f : la bille s'arrête à %.1f m" % [road.name, side, at_m])


## Straight through the first fork, almost along the edge between its two roads: the worst case for two floors that only touch.
func _graze(speed: float) -> void:
	var main: LevelRoad = _game.level.roads[0]
	var fork := main.slices[main.find_slice(_game.level.forks[0].from_m)]
	var worst := PackedStringArray()
	for angle in GRAZING_DEG:
		var way := fork.way.rotated(Vector3.UP, -deg_to_rad(angle))
		var from := fork.get_corner(1.0) - way * 3.0 + Vector3.UP * Level.BALL_RADIUS_M
		var highest := 0.0
		await _put(from, 0.0)
		for tick in int(4.0 / speed * Engine.physics_ticks_per_second):
			_ball.linear_velocity = Vector3(way.x * speed, _ball.linear_velocity.y, way.z * speed)
			await get_tree().physics_frame
			if _is_over_floor():
				highest = maxf(highest, _get_gap())
		worst.append("%.1f" % (highest * 1000.0))
		if highest > HIGHEST_M:
			_failures.append("fourche en biais, %.0f°, %.0f m/s : %.0f mm" % [angle, speed, highest * 1000.0])
	print("MESURE fourche en biais à %.0f m/s, angles %s : %s mm" % [speed, GRAZING_DEG, " / ".join(worst)])


func _fall() -> void:
	var level: Level = _game.level
	var relay := level.relays[0]
	await _put(relay.place, relay.heading)
	_ball.go_to(relay.place + relay.way.cross(Vector3.UP) * 8.0)
	await _wait(1.5)
	_check("une chute ramène au dernier relais", _ball.global_position.distance_to(relay.place) < PLACE_M)
	_check("la caméra regarde dans le sens du chemin", absf(angle_difference(_game.get_node("Camera").heading, relay.heading)) < 0.01)
	_game.get_node("EcranJeu").restart_pressed.emit()
	await _wait(0.5)
	_check("recommencer ramène au départ", _ball.global_position.distance_to(level.start.place) < PLACE_M)


func _put(place: Vector3, heading: float) -> void:
	_ball.go_to(place)
	_game.get_node("Camera").place_behind(heading)
	for tick in SETTLE_TICKS:
		_ball.linear_velocity = Vector3(0.0, _ball.linear_velocity.y, 0.0)
		await get_tree().physics_frame


func _wait(duration_s: float) -> void:
	for tick in int(duration_s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _get_slice(road: LevelRoad, at_m: float) -> LevelRoad.Slice:
	var low := 0
	var high := road.slices.size() - 1
	while high - low > 1:
		var middle := (low + high) / 2
		if road.slices[middle].at_m <= at_m:
			low = middle
		else:
			high = middle
	return road.slices[low]


func _get_place(road: LevelRoad, at_m: float, side: float) -> Vector3:
	var slice := _get_slice(road, at_m)
	return road.get_place(minf(at_m, road.points[-1].at_m)) + slice.right * side * (slice.half_m - Level.BALL_RADIUS_M) + Vector3.UP * Level.BALL_RADIUS_M


func _advance(road: LevelRoad, at_m: float) -> float:
	var slice := _get_slice(road, at_m)
	return maxf(at_m, slice.at_m + (_ball.global_position - slice.place).dot(slice.way))


## A ray can slip exactly between two triangles: a second one then looks 1 mm aside.
func _look_down() -> Dictionary:
	var hit := {}
	for aside: Vector3 in [Vector3.ZERO, Vector3(0.001, 0.0, 0.0007)]:
		var from := _ball.global_position + aside
		var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 20.0)
		query.exclude = [_ball.get_rid()]
		hit = get_world_3d().direct_space_state.intersect_ray(query)
		if hit:
			break
	return hit


func _is_over_floor() -> bool:
	return not _look_down().is_empty()


func _get_gap() -> float:
	var hit := _look_down()
	return (_ball.global_position.y - hit.position.y) * hit.normal.y - Level.BALL_RADIUS_M if hit else INF
