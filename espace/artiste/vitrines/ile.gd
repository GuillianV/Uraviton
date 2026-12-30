# The island in the real game: the tutorial, real ball and real camera, at any place.
# Pictures: TAILLES=390x665 python espace/artiste/regarder.py DOSSIER res://vitrines/ile.tscn 0.5,1.5 a=205,250
# Arguments: a=places in metres, one each second. chemin=raccourci. vue=x,z,metres: from above.
# compte=/tmp/a.txt: writes there what is drawn at each place, five places each second. sol=1: the island without anything on it.
# pas=0.3: that many seconds at each place, three times faster than one: instants 0.2,0.5,0.8.
# vol=2b0cbd8e7975c99f/52: the flight of a real game that starts after this second; a= is then a list of z, ball and camera as they really were.
# oeil=x,y,z,x,y,z: from the first place, towards the second.
# On a screen wider than the phone, the camera keeps the height of view of the phone and shows more on the sides (WIDE_FROM).
# haut=6: the ball that many metres above the floor. cap=40: the camera late in a turn, that many degrees to the left.
extends Node3D

const WIDE_FROM := Vector2(390.0, 665.0)  # the phone whose height of view is kept on wider screens

var _decor := "res://art/ile.tscn"
var _shown_s := 1.0  # 0.2 when only counting

var _game: Node3D
var _road: LevelRoad
var _places := PackedFloat64Array([0.0])
var _shown := -1
var _time_s := 0.0
var _count_path := ""
var _up_m := 0.0
var _late_deg := 0.0
var _aside := 0.0  # mur=1: the ball against the right wall, mur=-1: the left one
var _flight: Array[Array] = []  # [ball, camera] as recorded on the phone


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://niveaux/tutoriel.json"))
	data.decor = _decor
	var road := 0
	var view := PackedFloat64Array()
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"a": _places = parts[1].split_floats(",")
			"chemin": road = 1
			"sol": data.decor = "res://art/ile/terrain.scn"
			"compte":
				_count_path = parts[1]
				_shown_s = 0.2
			"pas": _shown_s = parts[1].to_float()
			"haut": _up_m = parts[1].to_float()
			"mur": _aside = parts[1].to_float()
			"cap": _late_deg = parts[1].to_float()
			"vol": _read_flight(parts[1].get_slice("/", 0), parts[1].get_slice("/", 1).to_float())
			"vue", "oeil": view = parts[1].split_floats(",")
	var copy := "user://ile_%d.json" % OS.get_process_id()  # several of these run at the same time
	FileAccess.open(copy, FileAccess.WRITE).store_string(JSON.stringify(data))
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = copy
	add_child(_game)
	DirAccess.remove_absolute(copy)
	_game.set_physics_process(false)
	_game.get_node("Bille").freeze = true
	_road = _game.level.roads[road]
	widen(_game.get_node("Camera"))
	if view:
		_game.get_node("EcranJeu").hide()
		var camera := Camera3D.new()
		add_child(camera)
		if view.size() == 6:
			camera.fov = 40.0
			camera.look_at_from_position(Vector3(view[0], view[1], view[2]), Vector3(view[3], view[4], view[5]))
		else:
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = view[2]
			camera.position = Vector3(view[0], 60, view[1])
			camera.rotation_degrees.x = -90
		camera.make_current()
		_places = []


static func widen(camera: Camera3D) -> void:
	if camera.get_viewport().get_visible_rect().size.aspect() <= WIDE_FROM.aspect():
		return
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov) / 2.0) / WIDE_FROM.aspect()))


func _physics_process(delta: float) -> void:
	if _shown >= 0 and fmod(_time_s, _shown_s) < _shown_s * 0.6 and fmod(_time_s + delta, _shown_s) >= _shown_s * 0.6:
		_write("à %d m : %d triangles, %d appels, ombres comprises" % [_places[_shown], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var wanted := mini(int(_time_s / _shown_s), _places.size() - 1)
	_time_s += delta
	if wanted == _shown or _places.is_empty():
		return
	_shown = wanted
	if _flight:
		_show_flight(_places[wanted])
		return
	var slice := _road.slices[_road.find_slice(_places[wanted])]
	var aside := slice.right * _aside * (slice.half_m - Level.BALL_RADIUS_M)
	_game.get_node("Bille").go_to(_road.get_place(_places[wanted]) + aside + Vector3.UP * (Level.BALL_RADIUS_M + _up_m))
	_game.get_node("Camera").place_behind(_road.slices[_road.find_slice(_places[wanted])].get_heading() + deg_to_rad(_late_deg))


func _read_flight(session: String, from_s: float) -> void:
	for line in FileAccess.get_file_as_string("/avis/traces.jsonl").split("\n", false):
		if session not in line:
			continue
		var poses: Array = JSON.parse_string(line).get("poses", [])
		for i in range(0, poses.size(), 11):
			var p := poses.slice(i, i + 11)
			if p[0] >= from_s and p[0] < from_s + 5.0:
				_flight.append([Vector3(p[1], p[2], p[3]), Transform3D(Basis(Quaternion(p[7], p[8], p[9], p[10]).normalized()), Vector3(p[4], p[5], p[6]))])


## The recorded moment nearest to this z.
func _show_flight(z: float) -> void:
	var best := _flight[0]
	for moment in _flight:
		if absf(moment[0].z - z) < absf(best[0].z - z):
			best = moment
	_game.get_node("Bille").go_to(best[0])
	var camera: Camera3D = _game.get_node("Camera")
	camera.set_physics_process(false)
	camera.global_transform = best[1]
	camera.reset_physics_interpolation()


func _write(text: String) -> void:
	if not _count_path:
		return
	var file := FileAccess.open(_count_path, FileAccess.READ_WRITE if FileAccess.file_exists(_count_path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(text)
