# Gives again moments of the user's play to the camera and tells, at each physics step, where the ball is and where the camera looks (virages.py).
# The ball is first led along the places he saw, and only the camera is free. From « libre », in seconds, the ball is free too.
extends Node3D

const TICKS_PER_S := 120.0

var _ball: RigidBody3D
var _camera: Camera3D
var _mask := 0


func _ready() -> void:
	var files := OS.get_cmdline_user_args()
	var plays: Array = JSON.parse_string(FileAccess.get_file_as_string(files[0]))
	var out := FileAccess.open(files[1], FileAccess.WRITE)
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	_ball = game.get_node("Bille")
	_camera = game.get_node("Camera")
	await get_tree().physics_frame
	game.set_physics_process(false)  # the rules would put the ball back
	_mask = _ball.collision_mask
	for play: Dictionary in plays:
		out.store_line(JSON.stringify(await _play(play)))
	print("FIN ", plays.size())
	get_tree().quit()


## One line for each step: seconds, x, z, heading of the camera, heading that turns the push.
func _play(play: Dictionary) -> Array:
	var places: Array = play.suite
	_ball.go_to(_get_vector(places[0].slice(1, 4)))
	_ball._deaf_s = 0.0
	_ball.aim = _get_vector(play.visee)
	_ball.collision_mask = 0
	_ball.gravity_scale = 0.0
	_camera.place_behind(play.cap)
	var rows := []
	var next := 0
	for tick in roundi(play.duree * TICKS_PER_S):
		var at_s := tick / TICKS_PER_S
		var pushed := Vector2.ZERO
		while next < play.gestes.size() and play.gestes[next][0] <= at_s:
			pushed += Vector2(play.gestes[next][1], play.gestes[next][2])
			next += 1
		if pushed:
			_ball.push(pushed)
		if at_s <= play.libre:
			_lead(places, at_s)
		elif _ball.collision_mask == 0:
			_ball.collision_mask = _mask
			_ball.gravity_scale = _ball.settings.gravity_factor
		await get_tree().physics_frame
		var here := _ball.global_position
		rows.append([snappedf(at_s, 1e-7), snappedf(here.x, 0.001), snappedf(here.z, 0.001), snappedf(_camera.heading, 1e-8), snappedf(_camera.get_push_heading(), 1e-8)])
	return rows


## Places are [seconds, x, y, z, speed when he left it (3), speed when he reached the next one (3), 1 if a wall was hit between the two].
func _lead(places: Array, at_s: float) -> void:
	while places.size() > 2 and places[1][0] <= at_s:
		places.pop_front()
	var part := clampf(inverse_lerp(places[0][0], places[1][0], at_s), 0.0, 1.0)
	_ball.global_position = _get_vector(places[0].slice(1, 4)).lerp(_get_vector(places[1].slice(1, 4)), part)
	_ball.linear_velocity = _get_vector(places[0].slice(4, 7)).lerp(_get_vector(places[0].slice(7, 10)), roundf(part) if places[0][10] else part)


func _get_vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])
