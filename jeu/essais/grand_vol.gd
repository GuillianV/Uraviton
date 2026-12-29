# Plays again short moments of the user (grand_vol.py), a little faster, slower or turned, and tells the flight from the ramp.
extends Node3D

const Flights := preload("res://essais/vols.gd")
const COMING_S := 0.6  # a push is spread over time: the gestures just before the start are given too, with the ball held

var _game: Node3D
var _ball: RigidBody3D
var _camera: Camera3D


func _ready() -> void:
	var plays: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = "res://niveaux/tutoriel.json"
	add_child(_game)
	_ball = _game.get_node("Bille")
	_camera = _game.get_node("Camera")
	await get_tree().physics_frame
	_game.set_physics_process(false)  # the rules would put the ball back
	for play: Dictionary in plays:
		print("VOL ", JSON.stringify(await _play(play)))
	get_tree().quit()


func _play(play: Dictionary) -> Dictionary:
	for name: String in play.reglages:
		_ball.settings.set(name, play.reglages[name])
	var place := Vector3(play.place[0], play.place[1], play.place[2])
	var speed := Vector3(play.vitesse[0], play.vitesse[1], play.vitesse[2])
	_ball.go_to(place)
	_ball._deaf_s = 0.0
	_camera.place_behind(play.cap)
	_ball.since_pull_s = play.depuis_tiree
	var flights := Flights.new(_game.level, _game.get_world_3d().direct_space_state, _ball)
	for tick in range(roundi(-COMING_S * 120.0), roundi(play.duree * 120.0)):
		var pushed := Vector2.ZERO
		while play.gestes and play.gestes[0][0] * 120.0 <= tick:
			var gesture: Array = play.gestes.pop_front()
			pushed += Vector2(gesture[1], gesture[2])
		if pushed:
			_ball.push(pushed)
		if tick <= 0:
			_ball.global_position = place
			_ball.linear_velocity = speed
			_ball.aim = Vector3(speed.x, 0.0, speed.z)
		await get_tree().physics_frame
		if tick < 0:
			continue
		var at_s := tick / 120.0
		var here := _ball.global_position
		var flight := flights.look(at_s, here, Vector2(_ball.linear_velocity.x, _ball.linear_velocity.z).length())
		var fell: bool = _game.level.is_fallen(here)
		if fell:
			flight = flights.stop(at_s, here)
		if flight and flight.t0 > play.avant - 0.3:  # from the ramp, not the hops before it
			return flight
		if fell:
			break
	return {}
