# The island in the real game, without changing the game: the tutorial is opened with another decor, real ball and real camera.
# Pictures: TAILLES=390x665 python espace/artiste/regarder.py DOSSIER res://vitrines/ile.tscn 0.5,1.5 a=205,250
# Arguments: a=places in metres, one each second. chemin=raccourci. decor=v4: the published one, to compare. vue=x,z,metres: from above.
# compte=/tmp/a.txt: writes there what is drawn at each place. sol=1: the island without anything on it.
extends Node3D

const SHOWN_S := 1.0

var _game: Node3D
var _road: LevelRoad
var _places := PackedFloat64Array([0.0])
var _shown := -1
var _time_s := 0.0
var _count_path := ""


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://niveaux/tutoriel.json"))
	data.decor = "res://art/ile.tscn"
	var road := 0
	var view := PackedFloat64Array()
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"a": _places = parts[1].split_floats(",")
			"chemin": road = 1
			"decor": data.decor = "res://art/decor_tutoriel.tscn"
			"sol": data.decor = "res://art/ile/terrain.scn"
			"compte": _count_path = parts[1]
			"vue": view = parts[1].split_floats(",")
	var copy := "user://ile_%d.json" % OS.get_process_id()  # several of these run at the same time
	FileAccess.open(copy, FileAccess.WRITE).store_string(JSON.stringify(data))
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = copy
	add_child(_game)
	DirAccess.remove_absolute(copy)
	_game.set_physics_process(false)
	_game.get_node("Bille").freeze = true
	_road = _game.level.roads[road]
	if view:
		_game.get_node("EcranJeu").hide()
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = view[2]
		camera.position = Vector3(view[0], 60, view[1])
		camera.rotation_degrees.x = -90
		add_child(camera)
		camera.make_current()
		_places = []


func _physics_process(delta: float) -> void:
	if _shown >= 0 and fmod(_time_s, SHOWN_S) < SHOWN_S * 0.6 and fmod(_time_s + delta, SHOWN_S) >= SHOWN_S * 0.6:
		_write("à %d m : %d triangles, %d appels, ombres comprises" % [_places[_shown], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var wanted := mini(int(_time_s / SHOWN_S), _places.size() - 1)
	_time_s += delta
	if wanted == _shown or _places.is_empty():
		return
	_shown = wanted
	_game.get_node("Bille").go_to(_road.get_place(_places[wanted]) + Vector3.UP * Level.BALL_RADIUS_M)
	_game.get_node("Camera").place_behind(_road.slices[_road.find_slice(_places[wanted])].get_heading())


func _write(text: String) -> void:
	if not _count_path:
		return
	var file := FileAccess.open(_count_path, FileAccess.READ_WRITE if FileAccess.file_exists(_count_path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(text)
