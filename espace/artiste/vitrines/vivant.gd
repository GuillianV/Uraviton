# M067: the whole island alive, in the wind (first turn: M064). Arguments: those of ile.gd (a=, compte=, vue=, oeil=), and
# densite=0.5: half of the grass. sans=Herbe,chene: hides what bears these names, to know what each one costs. roule=1: the ball really rolls, pushed as by a finger, with the camera of the game.
# pixels=1080: the levels of detail of a screen that wide, whatever the size of the picture. cases=16: the things grouped by squares of 16 m.
extends "res://vitrines/ile.gd"

const CASES := preload("res://vitrines/cases.gd")
const WANTED_MPS := 9.0
const PIXELS_PER_S := 420.0  # the finger of a calm player

var _rolls := false
var _ball: RigidBody3D


func _ready() -> void:
	_decor = "res://art/ile_vivante.tscn"
	var hidden := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("densite="):
			var density := argument.get_slice("=", 1).to_float()
			get_tree().node_added.connect(func(node: Node) -> void:  # before its _ready(), that sows
				if "density" in node:
					node.density = density)
		if argument.begins_with("sans="):
			hidden = argument.get_slice("=", 1).split(",")
		_rolls = _rolls or argument == "roule=1"
	super()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("pixels="):
			get_window().mesh_lod_threshold = get_window().size.x / argument.get_slice("=", 1).to_float()
		if argument.begins_with("cases="):
			CASES.cut(_game, argument.get_slice("=", 1).to_float())
	for name_start in hidden:
		for part in _game.level.find_children(name_start + "*", "", true, false):
			part.hide()
	_ball = _game.get_node("Bille")
	if _rolls:
		_ball.go_to(_road.get_place(_places[0]) + Vector3.UP * Level.BALL_RADIUS_M)
		_game.get_node("Camera").place_behind(_road.slices[_road.find_slice(_places[0])].get_heading())
		_ball.freeze = false
		_game.set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not _rolls:
		super(delta)
		return
	var at: LevelRoad.Slice = _road.slices[0]
	for slice in _road.slices:
		if slice.place.distance_squared_to(_ball.position) < at.place.distance_squared_to(_ball.position):
			at = slice
	_time_s += delta
	if fmod(_time_s, 0.25) < delta:
		_write("%d m, %.1f m/s : %d triangles, %d appels" % [at.at_m, _ball.linear_velocity.length(), TRIANGLES.count_view(self)[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var ahead := _road.get_place(at.at_m + 5.0)
	var wanted := (Vector3(ahead.x, 0.0, ahead.z) - Vector3(_ball.position.x, 0.0, _ball.position.z)).normalized() * WANTED_MPS
	var missing := (wanted - _ball.linear_velocity * Vector3(1, 0, 1)).rotated(Vector3.UP, -_game.get_node("Camera").get_push_heading())
	_ball.push(Vector2(missing.x, missing.z).limit_length(1.0) * PIXELS_PER_S * delta)
