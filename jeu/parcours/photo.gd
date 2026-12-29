# Pictures of a level: from the camera of the game at any place of a road, and from above.
# python -m outils.jeu photo /tmp/a.png --scene res://parcours/photo.tscn --instants 0.5,1.5,2.5 -- niveau=res://parcours/exemple.json a=depart,35,virage
# Each place is shown for one second. dessus=1: from above, with the distances. chemin=raccourci: distances and names of that road.
extends Node3D

const SHOWN_S := 1.0
const FROM_ABOVE_M := 100.0
const MARGIN := 1.12
const TICK_M := 10.0
const LETTER_PART := 0.0011  # of the height seen, for one pixel of a letter

var _level: Level
var _road: LevelRoad
var _game: Node3D
var _places: PackedStringArray = ["depart"]
var _shown := -1
var _time_s := 0.0


func _ready() -> void:
	var path := "res://niveaux/tutoriel.json"
	var road_name := ""
	var is_from_above := false
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"niveau": path = parts[1]
			"chemin": road_name = parts[1]
			"a": _places = parts[1].split(",")
			"dessus": is_from_above = parts[1] == "1"
			_: push_error("argument inconnu : " + argument)
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = path
	add_child(_game)
	_game.set_physics_process(false)  # the ball is shown at the finish without ending the game
	_level = _game.level
	if not _level:
		get_tree().quit(1)
		set_physics_process(false)
		return
	_road = _level.roads[0]
	for road in _level.roads:
		if road.name == road_name:
			_road = road
	if is_from_above:
		_look_from_above()
	else:
		_game.get_node("Bille").freeze = true


func _physics_process(delta: float) -> void:
	var wanted := mini(int(_time_s / SHOWN_S), _places.size() - 1)
	_time_s += delta
	if wanted == _shown or not _game.get_node("Bille").freeze:
		return
	_shown = wanted
	var at_m := float(_places[wanted])
	if not _places[wanted].is_valid_float():
		var i := _road.find_point(_places[wanted])
		if i < 0:
			push_error("point inconnu : " + _places[wanted])
			return
		at_m = _road.points[i].at_m
	_game.get_node("Bille").go_to(_road.get_place(at_m) + Vector3.UP * Level.BALL_RADIUS_M)
	_game.get_node("Camera").place_behind(_road.slices[_road.find_slice(at_m)].get_heading())


func _look_from_above() -> void:
	for overlay: String in ["EcranJeu", "Panneau"]:
		_game.get_node(overlay).hide()
	var box := _level.get_box()
	var screen := get_viewport().get_visible_rect().size
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = maxf(box.size.z, box.size.x / screen.aspect()) * MARGIN
	camera.position = box.get_center() + Vector3.UP * FROM_ABOVE_M
	camera.rotation.x = -PI / 2.0
	camera.far = 2.0 * FROM_ABOVE_M
	add_child(camera)
	camera.make_current()
	for road in _level.roads:
		for tick in int(road.points[-1].at_m / TICK_M) + 1:
			var slice := road.slices[road.find_slice(tick * TICK_M)]
			_write("%d" % (tick * TICK_M), slice, -1.0, camera.size)
		for point in road.points:
			if point.nom:
				_write(point.nom, road.slices[road.find_slice(point.at_m)], 1.0, camera.size, point.number % 3)


## Names on the right of the road, distances on the left. row: under each other, names of near points stay readable.
func _write(text: String, slice: LevelRoad.Slice, side: float, seen_m: float, row := 0) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = 22 if side > 0.0 else 16
	label.outline_size = 8
	label.modulate = Color.WHITE if side > 0.0 else Color(1.0, 0.9, 0.4)
	label.outline_modulate = Color(0.05, 0.1, 0.2)
	label.pixel_size = seen_m * LETTER_PART * 0.7
	label.position = slice.get_corner(side, 0.3)
	var out := slice.right * side
	if absf(out.x) > 0.5:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if out.x > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
	else:
		label.position += out * label.pixel_size * (14.0 + 24.0 * row)
	add_child(label)
