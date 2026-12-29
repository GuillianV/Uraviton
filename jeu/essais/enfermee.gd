# Looks for closed pits: places where the ball can lie, and from where no swipe brings it back to the path nor makes it fall.
# godot --headless --path jeu --fixed-fps 60 res://essais/enfermee.tscn -- image=/tmp/creux.png
# On a level: niveau=res://niveaux/x.json   (all its roads count; mesurer.py runs it with the rest)
# On another scene: scene=res://x.tscn chemin=/tmp/chemin.json   ([[x, y, z], ...], from the start to the finish)
# 1. A ball is laid every 0.5 m on everything solid, tops of walls too, and pushed about at random for 15 s.
#    Not all at once: the engine holds 10240 bodies, and a wide level needs more. No ball where another one already came back from.
#    When a ball comes back, every place where it lay or rolled slowly is known as good: the others stop when they roll there.
#    Not the places it flew over: a ball that jumps across a pit does not prove that one can leave it.
# 2. From where the ones that did not come back lie, 100 new balls try for 20 s. None comes back: the pit is closed.
extends Node3D

const Robot := preload("res://essais/robot.gd")
const RADIUS_M := 0.5
const STEP_M := 0.5
const NEAR_M := 1.0  # this close to the path, the ball is back on it
const LEVEL_M := 1.2  # and at about its height
const FIRST_S := 15.0
const SECOND_S := 20.0
const TRIES_PER_PIT := 100
const LONGEST_SWIPE_PX := 540.0  # 9 swipes out of 10 of the user are shorter
const SHORTEST_SWIPE_PX := 60.0
const MOST_TRIES := 1200  # in all, so that a level full of pits still ends in about a minute
const MOST_BALLS := 1500  # at the same time
const CELL_M := 0.5
const SLOW_MPS := 1.0
const PIXELS_PER_M := 12.0
const TICKS_PER_S := 120


class Eye extends Camera3D:
	var heading := 0.0

	func get_push_heading() -> float:
		return heading


var _scene := "res://principal.tscn"
var _image := ""
var _level_path := ""
var _level: Level
var _out := ""  # the closed pits as JSON, for mesurer.py
var _only_path := ""
var _dice := RandomNumberGenerator.new()
var _legs: Array[PackedVector3Array] = []
var _ball: RigidBody3D
var _eye := Eye.new()
var _bounds := AABB()
var _probes: Array[Dictionary] = []
var _waiting: Array[Vector3] = []  # where a ball is still to be laid
var _stuck: Array[Vector3] = []  # where the ones that did not come back ended
var _pits: Array[Dictionary] = []
var _good := {}  # cells from where a ball came back
var _tries := TRIES_PER_PIT
var _tick := 0
var _round := 0
var _laid := 0


func _ready() -> void:
	_dice.seed = 1
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"scene": _scene = parts[1]
			"chemin": _only_path = parts[1]
			"image": _image = parts[1]
			"niveau": _level_path = parts[1]
			"sortie": _out = parts[1]
			"graine": _dice.seed = int(parts[1])
	var game: Node = load(_scene).instantiate()
	if _level_path:
		game.level_path = _level_path
	add_child(game)
	_level = game.get("level")
	if _level_path and not _level:
		push_error("le niveau ne s'ouvre pas : " + _level_path)
		get_tree().quit(1)
		set_physics_process(false)
		return
	add_child(_eye)
	_ball = get_tree().get_first_node_in_group("bille")
	_ball.freeze = true
	_ball.collision_layer = 0
	_ball.collision_mask = 0
	for shape: CollisionShape3D in game.find_children("*", "CollisionShape3D", true, false):
		if shape.get_parent() is StaticBody3D:
			var box: AABB = shape.global_transform * shape.shape.get_debug_mesh().get_aabb()
			_bounds = box if _bounds.size == Vector3.ZERO else _bounds.merge(box)


func _physics_process(_delta: float) -> void:
	_tick += 1
	if _tick < 3:
		return  # the bodies enter the physics space
	if _round == 0:
		_read_path()
		_lay_everywhere()
		_round = 1
		_tick = 3
		return
	if _tick % 6 == 0:
		_look()
		if _round == 1:
			_lay_more()
	_push_all()
	if not _waiting.is_empty() or not _probes.is_empty() and (_round == 1 or _tick < SECOND_S * TICKS_PER_S):
		return
	if _round == 1:
		_gather_pits()
		_round = 2
		_tick = 3
		if not _pits.is_empty():
			return
	_finish()


func _read_path() -> void:
	if _level:
		for road in _level.roads:
			var places := _level.get_points(road.name)
			for index in places.size() - 1:
				_legs.append(PackedVector3Array([places[index], places[index + 1]]))
		return
	if _only_path:
		var points := PackedVector3Array()
		for point: Array in JSON.parse_string(FileAccess.get_file_as_string(_only_path)):
			points.append(Vector3(point[0], point[1], point[2]))
		for index in points.size() - 1:
			_legs.append(PackedVector3Array([points[index], points[index + 1]]))
		return
	for from in Robot.PLACES.size():
		for to: int in Robot.WAYS[from]:
			_legs.append(PackedVector3Array([_get_floor(Robot.PLACES[from]), _get_floor(Robot.PLACES[to])]))


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func _get_floor(place: Vector2) -> Vector3:
	var hit := _cast(Vector3(place.x, _bounds.end.y + 1.0, place.y), Vector3(place.x, _bounds.position.y - 1.0, place.y))
	return hit.position + Vector3.UP * RADIUS_M


func _get_gap(place: Vector3) -> Vector3:
	var best := Vector3.INF
	for leg in _legs:
		var gap := Geometry3D.get_closest_point_to_segment(place, leg[0], leg[1]) - place
		if gap.length_squared() < best.length_squared():
			best = gap
	return best


func _is_back(place: Vector3) -> bool:
	if _level.is_fallen(place) if _level else place.y < _ball.global_position.y - _ball.settings.fall_depth_m:
		return true
	var gap := _get_gap(place)
	return Vector2(gap.x, gap.z).length() < NEAR_M and absf(gap.y) < LEVEL_M


func _lay_everywhere() -> void:
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = SphereShape3D.new()
	room.shape.radius = RADIUS_M - 0.05
	room.collision_mask = 1
	var x := _bounds.position.x + STEP_M / 2.0
	while x < _bounds.end.x:
		var z := _bounds.position.z + STEP_M / 2.0
		while z < _bounds.end.z:
			var top := _bounds.end.y + 1.0
			while true:
				var hit := _cast(Vector3(x, top, z), Vector3(x, _bounds.position.y - 1.0, z))
				if hit.is_empty():
					break
				top = hit.position.y - 0.05
				var place: Vector3 = hit.position + hit.normal * (RADIUS_M + 0.01)
				room.transform.origin = place
				if hit.normal.y > 0.5 and get_world_3d().direct_space_state.intersect_shape(room, 1).is_empty():
					_laid += 1
					if not _is_back(place):
						_waiting.append(place)
			z += STEP_M
		x += STEP_M
	for index in range(_waiting.size() - 1, 0, -1):  # in any order, so that the first ones tell about everywhere
		var other := _dice.randi_range(0, index)
		var place := _waiting[index]
		_waiting[index] = _waiting[other]
		_waiting[other] = place


func _lay_more() -> void:
	while not _waiting.is_empty() and _probes.size() < MOST_BALLS:
		var place: Vector3 = _waiting.pop_back()
		if not _good.has(_get_cell(place)):
			_add_probe(place, -1)


func _get_cell(place: Vector3) -> Vector3i:
	return Vector3i((place / CELL_M).floor())


func _add_probe(place: Vector3, pit: int) -> void:
	var ball: RigidBody3D = _ball.duplicate()
	ball.camera = _eye
	ball.collision_layer = 0
	ball.collision_mask = 1  # the balls do not touch each other
	ball.freeze = false
	ball.position = place
	add_child(ball)
	_probes.append({"ball": ball, "from": place, "pit": pit, "trail": {}, "born": _tick, "next": _tick + _dice.randi_range(30, 90)})


func _look() -> void:
	var left: Array[Dictionary] = []
	for probe in _probes:
		var place: Vector3 = probe.ball.global_position
		var cell := _get_cell(place)
		var on_ground := not _cast(place, place + Vector3.DOWN * (RADIUS_M + 0.1)).is_empty()
		if not _is_back(place) and not (on_ground and _good.has(cell)):
			if on_ground and probe.ball.linear_velocity.length() < SLOW_MPS:
				probe.trail[cell] = true
			if _round == 1 and _tick - probe.born > FIRST_S * TICKS_PER_S:
				_stuck.append(place)
				probe.ball.queue_free()
			else:
				left.append(probe)
			continue
		_good.merge(probe.trail)
		if probe.pit >= 0:
			_pits[probe.pit].back += 1
		probe.ball.queue_free()
	_probes = left


## Half of the swipes aim at the path, the others anywhere.
func _push_all() -> void:
	for probe in _probes:
		if _tick < probe.next:
			continue
		probe.next = _tick + _dice.randi_range(24, 84)
		var way := Vector2.from_angle(_dice.randf_range(-PI, PI))
		if _dice.randf() < 0.5:
			var gap := _get_gap(probe.ball.global_position)
			way = Vector2(gap.x, gap.z).normalized()
		probe.ball.push(way * _dice.randf_range(SHORTEST_SWIPE_PX, LONGEST_SWIPE_PX))


func _gather_pits() -> void:
	for place in _stuck:
		var found := false
		for pit in _pits:
			if place.distance_to(pit.places[0]) < 2.5:
				pit.places.append(place)
				found = true
				break
		if not found:
			_pits.append({"places": [place], "back": 0})
	_tries = mini(TRIES_PER_PIT, MOST_TRIES / maxi(_pits.size(), 1))
	for index in _pits.size():
		var places: Array = _pits[index].places
		for attempt in _tries:
			_add_probe(places[attempt % places.size()], index)


func _finish() -> void:
	var closed: Array[Vector3] = []
	for index in _pits.size():
		var pit := _pits[index]
		var box := AABB(pit.places[0], Vector3.ZERO)
		for place: Vector3 in pit.places:
			box = box.expand(place)
		for probe in _probes:
			if probe.pit == index:
				box = box.expand(probe.ball.global_position)
		var center := box.get_center()
		if pit.back == 0:
			closed.append(center)
		print("%s x %.1f, y %.1f, z %.1f : %d billes sur %d reviennent, %d y avaient fini au premier essai ; le centre de la bille y bouge de %.1f x %.1f m" % [
			"CREUX FERMÉ" if pit.back == 0 else "sortie difficile", center.x, center.y, center.z, pit.back, _tries, pit.places.size(), box.size.x, box.size.z])
	print("%d creux fermé(s), %d billes posées partout" % [closed.size(), _laid])
	if _out:
		FileAccess.open(_out, FileAccess.WRITE).store_string(JSON.stringify(closed.map(func(c: Vector3) -> Array: return [c.x, c.y, c.z])))
	if _image:
		_draw_map(closed)
	get_tree().quit(1 if closed else 0)
	set_physics_process(false)


## Seen from above, x to the right, z down. Lighter is higher, white is the path, red the closed pits.
func _draw_map(closed: Array[Vector3]) -> void:
	var map := Image.create(ceili(_bounds.size.x * PIXELS_PER_M), ceili(_bounds.size.z * PIXELS_PER_M), false, Image.FORMAT_RGB8)
	map.fill(Color(0.1, 0.12, 0.18))
	for column in map.get_width():
		for line in map.get_height():
			var x := _bounds.position.x + (column + 0.5) / PIXELS_PER_M
			var z := _bounds.position.z + (line + 0.5) / PIXELS_PER_M
			var hit := _cast(Vector3(x, _bounds.end.y + 1.0, z), Vector3(x, _bounds.position.y - 1.0, z))
			if hit:
				map.set_pixel(column, line, Color.from_hsv(0.3, 0.3, 0.35 + 0.5 * inverse_lerp(_bounds.position.y, _bounds.end.y, hit.position.y)))
	for leg in _legs:
		var steps := ceili(leg[0].distance_to(leg[1]) * PIXELS_PER_M)
		for step in steps:
			_dot(map, leg[0].lerp(leg[1], float(step) / steps), 1, Color.WHITE)
	for center in closed:
		_dot(map, center, 9, Color.RED)
	map.save_png(_image)


func _dot(map: Image, place: Vector3, half: int, color: Color) -> void:
	var middle := Vector2i(roundi((place.x - _bounds.position.x) * PIXELS_PER_M), roundi((place.z - _bounds.position.z) * PIXELS_PER_M))
	map.fill_rect(Rect2i(middle - Vector2i(half, half), Vector2i(2 * half, 2 * half)), color)
