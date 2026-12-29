# The island in the real game, without changing the game: the tutorial is opened with another decor, real ball and real camera.
# Pictures: TAILLES=390x665 python espace/artiste/regarder.py DOSSIER res://vitrines/ile.tscn 0.5,1.5 a=205,250
# Arguments: a=places in metres, one each second. chemin=raccourci. decor=v4: the published one, to compare. vue=x,z,metres: from above.
# compte=/tmp/a.txt: writes there what is drawn at each place, five places each second. sol=1: the island without anything on it.
# haut=6: the ball that many metres above the floor. cap=40: the camera late in a turn, that many degrees to the left.
extends Node3D

var _shown_s := 1.0  # 0.2 when only counting

var _game: Node3D
var _road: LevelRoad
var _places := PackedFloat64Array([0.0])
var _shown := -1
var _time_s := 0.0
var _count_path := ""
var _up_m := 0.0
var _late_deg := 0.0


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
			"compte":
				_count_path = parts[1]
				_shown_s = 0.2
			"haut": _up_m = parts[1].to_float()
			"cap": _late_deg = parts[1].to_float()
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
	if _shown >= 0 and fmod(_time_s, _shown_s) < _shown_s * 0.6 and fmod(_time_s + delta, _shown_s) >= _shown_s * 0.6:
		_write("à %d m : %d triangles, %d appels, ombres comprises" % [_places[_shown], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var wanted := mini(int(_time_s / _shown_s), _places.size() - 1)
	_time_s += delta
	if wanted == _shown or _places.is_empty():
		return
	_shown = wanted
	_game.get_node("Bille").go_to(_road.get_place(_places[wanted]) + Vector3.UP * (Level.BALL_RADIUS_M + _up_m))
	_game.get_node("Camera").place_behind(_road.slices[_road.find_slice(_places[wanted])].get_heading() + deg_to_rad(_late_deg))


func _write(text: String) -> void:
	if not _count_path:
		return
	var file := FileAccess.open(_count_path, FileAccess.READ_WRITE if FileAccess.file_exists(_count_path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(text)
