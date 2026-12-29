# The lawn of an island: touching it is a fall, at once. Flying over it and landing on the path is not, nor rolling against a wall. Without an island nothing changes.
# A straight path between two walls, and a block of lawn on its right.
# godot --headless --path jeu --fixed-fps 60 res://tests/pelouse.tscn
extends Node3D

const SPEEDS: Array[float] = [25.0, 30.0, 35.0]
const LAWN_M := -0.35  # nearest that the island comes under the path
const LOW_LAWN_M := -2.0  # made again, lower
const FALL_M := 3.0
const RADIUS_M := Level.BALL_RADIUS_M
const HALF_ROAD_M := 3.0

var _level_path := "user://pelouse_%d.json" % OS.get_process_id()  # two posts may run this test at once
var _decor_path := "user://pelouse_%d.tscn" % OS.get_process_id()
var _game: Node3D
var _ball: RigidBody3D
var _journal := JournalReader.new()
var _failures := PackedStringArray()


## Reads what the game says to the page: off the browser, the journal prints it.
class JournalReader extends Logger:
	var falls: Array[Dictionary] = []

	func _log_message(message: String, _is_error: bool) -> void:
		if message.begins_with("JOURNAL "):
			var line: Dictionary = JSON.parse_string(message.trim_prefix("JOURNAL "))
			if line.kind == "chute":
				falls.append(line)


func _ready() -> void:
	OS.add_logger(_journal)
	await _open(LAWN_M)
	for speed in SPEEDS:
		await _check_over_wall(speed, LAWN_M)
		await _check_flight(speed)
		await _check_wall(speed)
	await _open(LOW_LAWN_M)
	await _check_over_wall(30.0, LOW_LAWN_M)
	await _open(INF)
	_check("sans île, aucune pelouse", _game.level._lawn == null)
	await _check_over_wall(30.0, -FALL_M)
	var island: Node = load("res://art/ile_vivante.tscn").instantiate()
	var level := Level.new()
	level.add_child(island)
	add_child(level)
	_check("la pelouse de l'île de l'artiste est trouvée", level._lawn != null)
	DirAccess.remove_absolute(_level_path)
	DirAccess.remove_absolute(_decor_path)
	OS.remove_logger(_journal)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## The game on the path, with the top of the lawn at this height. INF: no island.
func _open(lawn_m: float) -> void:
	if _game:
		_game.free()
	var lawn := MeshInstance3D.new()
	lawn.mesh = BoxMesh.new()
	lawn.mesh.size = Vector3(40, 1, 200)
	lawn.mesh.material = Level.LAWN
	lawn.position = Vector3(HALF_ROAD_M + 0.5 + 20.0, lawn_m - 0.5, -50.0)
	var scene := PackedScene.new()
	scene.pack(lawn)
	ResourceSaver.save(scene, _decor_path)
	scene.take_over_path(_decor_path)
	lawn.free()
	var file := FileAccess.open(_level_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"nom": "pelouse", "numero": 0, "decor": "" if lawn_m == INF else _decor_path, "chemins": [{"points": [
		{"en": [0, 0, 6], "largeur": 2.0 * HALF_ROAD_M, "gauche": "mur", "droite": "mur", "chute": FALL_M},
		{"en": [0, 0, 0], "role": "depart"},
		{"en": [0, 0, -20], "role": "relais"},
		{"en": [0, 0, -110], "role": "arrivee"},
		{"en": [0, 0, -122]},
	]}]}))
	file.close()
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = _level_path
	add_child(_game)
	_ball = _game.get_node("Bille")
	_ball.go_to(_game.level.relays[0].place)
	await _wait(0.1)


## Lost as soon as its lowest point is under lost_m, and back to the relay.
func _check_over_wall(speed: float, lost_m: float) -> void:
	var before := _journal.falls.size()
	_ball.go_to(Vector3(0, RADIUS_M, -25))
	_ball.linear_velocity = Vector3(1, 0, -1).normalized() * speed + Vector3.UP * 6.0
	await _wait(2.5)
	var title := "%.0f m/s par-dessus le mur, perdue à %.2f m" % [speed, lost_m]
	_check("%s : une seule chute" % title, _journal.falls.size() == before + 1)
	if _journal.falls.size() > before:
		var deep: float = lost_m - (_journal.falls[-1].y - RADIUS_M)
		_check("%s : enfoncée de moins de son rayon (%.1f m)" % [title, deep], deep > -0.06 and deep < RADIUS_M)
	_check("%s : elle attend au relais" % title, _ball.global_position.distance_to(_game.level.relays[0].place) < 0.05)


## From over the lawn to the path.
func _check_flight(speed: float) -> void:
	var before := _journal.falls.size()
	var to_road := Vector3(-11, 0, 0)
	_ball.go_to(Vector3(10, 7, -25))
	_ball.linear_velocity = to_road + Vector3.FORWARD * sqrt(speed * speed - to_road.length_squared())
	var is_over_lawn: bool = not _game.level._lawn.intersect_segment(_ball.global_position, _ball.global_position + Vector3.DOWN * 10.0).is_empty()
	await _wait(0.1)  # until then the ball still has its last contact
	var ticks := 0
	while not _ball.get_floor_material() and ticks < 2 * Engine.physics_ticks_per_second:
		await get_tree().physics_frame
		ticks += 1
	var place := _ball.global_position
	await _wait(0.3)
	_check("%.0f m/s, un vol au-dessus de la pelouse se pose sur le chemin sans chute" % speed, is_over_lawn and absf(place.x) < HALF_ROAD_M and _journal.falls.size() == before)


## The finger pushes it against the wall beside the lawn.
func _check_wall(speed: float) -> void:
	var before := _journal.falls.size()
	_ball.go_to(Vector3(HALF_ROAD_M - RADIUS_M - 0.05, RADIUS_M, -25))
	_game.get_node("Camera").place_behind(0.0)
	_ball.linear_velocity = Vector3.FORWARD * speed
	for tick in Engine.physics_ticks_per_second:
		_ball.push(Vector2(4, 0))
		await get_tree().physics_frame
	_check("%.0f m/s, rouler contre le mur ne déclenche rien" % speed, _ball.global_position.x > 1.0 and _journal.falls.size() == before)


func _wait(duration_s: float) -> void:
	for tick in roundi(duration_s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)
