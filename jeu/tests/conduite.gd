# Drives the ball of the main scene alone on a flat floor, prints what it measures, and fails when a rule of driving is broken.
# godot --headless --path jeu --fixed-fps 60 res://tests/conduite.tscn
# Another value of a setting, for one run: ... res://tests/conduite.tscn -- push_mps_per_pixel=0.1
extends Node3D

const FLOOR_SIZE_M := 600.0
const WALL_THICKNESS_M := 1.0
const SWIPE_S := 0.2
const STOPPED_MPS := 0.1
const BALL_START := Vector3(0.0, 0.5, 0.0)
## The usual gesture of the user, session d679cb8968b9aaa1: 161 pixels in 0.2 s, one every 0.5 s.
const USER_SWIPE_PX := 161.0
const USER_REST_S := 0.3
const WALL_Z_M := -12.0

var _world: Node3D
var _ball: RigidBody3D
var _camera: Camera3D
var _finger := Vector2.ZERO
var _angles_deg: Array[float] = []  # of the camera away from its first heading, one per image
var _failures := PackedStringArray()


func _ready() -> void:
	await _measure_delay()
	await _measure_swipe()
	await _measure_top_speed()
	await _measure_side_swipe()
	await _measure_bounce("rebond de face", 0.0)
	await _measure_bounce("rebond avec 15 degrés de biais", 15.0)
	await _measure_bounce("rebond avec 45 degrés de biais", 45.0)
	await _measure_user_launch()
	await _measure_user_turn()
	await _measure_user_stop()
	await _measure_walls()
	await _measure_u_turn()
	await _measure_repeated_pulls()
	await _check_same_path()
	await _check_same_speed()
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _measure_delay() -> void:
	await _start()
	var from := _ball.global_position
	_drag(Vector2(0, -10))
	var time_s := 0.0
	while Vector2(_ball.global_position.x - from.x, _ball.global_position.z - from.z).length() < 0.001 and time_s < 1.0:
		time_s += await _frame()
	_say("délai entre le geste et le mouvement", time_s * 1000.0, "ms")
	_check(time_s < 0.05, "la bille part en moins de 50 ms")


func _measure_swipe() -> void:
	await _start()
	await _swipe(Vector2(0, -100))
	var from := _ball.global_position
	var speed := _get_speed()
	_say("vitesse après un geste de 100 pixels", speed, "m/s")
	var time_s := 0.0
	while _get_speed() > STOPPED_MPS and time_s < 20.0:
		time_s += await _frame()
	_say("distance d'arrêt après ce geste", from.distance_to(_ball.global_position), "m")
	_say("temps d'arrêt après ce geste", time_s, "s")


func _measure_top_speed() -> void:
	await _start()
	var top := 0.0
	for swipe in 12:
		await _swipe(Vector2(0, -300))
		top = maxf(top, _get_speed())
		await _wait(0.15)
	_say("vitesse la plus haute, gestes de 300 pixels répétés", top, "m/s")


func _measure_side_swipe() -> void:
	await _start()
	await _swipe(Vector2(0, -100))
	var from := _ball.global_position
	var heading := _get_velocity()
	await _swipe(Vector2(100, 0))
	_say("changement de direction après 100 pixels vers la droite", rad_to_deg(heading.angle_to(_get_velocity())), "degrés")
	_say("avance pendant ce virage", from.z - _ball.global_position.z, "m")


func _measure_bounce(title: String, slant_deg: float) -> void:
	await _start()
	_add_box(Vector3(60, 3, WALL_THICKNESS_M), Vector3(0, 1.5, WALL_Z_M), slant_deg)
	_angles_deg.clear()
	while _ball.global_position.z > WALL_Z_M / 2.0:
		await _swipe(Vector2(0, -USER_SWIPE_PX))
		await _wait(USER_REST_S)
	var speed_back := 0.0
	var time_s := 0.0
	while time_s < 5.0:
		time_s += await _frame()
		speed_back = maxf(speed_back, _ball.linear_velocity.z)
	var angles := _angles_deg
	_say("%s : vitesse vers l'arrière" % title, speed_back, "m/s")
	_say("%s : plus grand angle de la caméra" % title, angles.max(), "degrés")
	_say("%s : angle de la caméra 5 s après" % title, angles[-1], "degrés")
	_check(speed_back > 1.0 or slant_deg != 0.0, "%s : la bille rebondit" % title)
	_check(angles.max() < 1.0, "%s : la caméra ne tourne pas" % title)


func _measure_user_launch() -> void:
	await _start()
	var from := _ball.global_position
	var time_s := 0.0
	var reached := {0.001: INF, 5.0: INF, 10.0: INF}
	var after_swipes := PackedStringArray()
	for swipe in 8:
		for image in 30:
			if image < 12:
				_drag(Vector2(0, -USER_SWIPE_PX / 12.0))
			time_s += await _frame()
			if from.z - _ball.global_position.z > 0.001:
				reached[0.001] = minf(reached[0.001], time_s)
			for speed: float in [5.0, 10.0]:
				if _get_speed() >= speed:
					reached[speed] = minf(reached[speed], time_s)
		after_swipes.append("%.1f" % _get_speed())
	_say("ses gestes : délai du premier mouvement", reached[0.001] * 1000.0, "ms")
	_say("ses gestes : temps pour 5 m/s", reached[5.0], "s")
	_say("ses gestes : temps pour 10 m/s", reached[10.0], "s")
	print("MESURE ses gestes : vitesse 0,5 s après le début de chacun : %s m/s" % " / ".join(after_swipes))


func _measure_user_turn() -> void:
	await _start()
	_ball.linear_velocity = Vector3(0, 0, -8)
	await _swipe(Vector2(USER_SWIPE_PX, 0))
	await _wait(USER_REST_S)
	_say("ses gestes : virage à 8 m/s, après un geste de côté", rad_to_deg(Vector3.FORWARD.angle_to(_get_velocity())), "degrés")


func _measure_user_stop() -> void:
	await _start()
	_ball.linear_velocity = Vector3(0, 0, -8)
	await _wait(0.02)
	var from := _ball.global_position
	var time_s := 0.0
	while _get_speed() > STOPPED_MPS and time_s < 30.0:
		time_s += await _frame()
	_say("arrêt depuis 8 m/s sans doigt : distance", from.distance_to(_ball.global_position), "m")
	_say("arrêt depuis 8 m/s sans doigt : temps", time_s, "s")


## The ball is thrown from so near that it loses almost nothing on the way.
func _measure_walls() -> void:
	var parts: Array[float] = []
	for speed: float in [4.0, 8.0, 12.0]:
		await _start()
		_add_box(Vector3(60, 3, WALL_THICKNESS_M), Vector3(0, 1.5, -1.3), 0.0)
		await _wait(0.1)
		_ball.linear_velocity = Vector3(0, 0, -speed)
		var back := 0.0
		for image in 30:
			await _frame()
			back = maxf(back, _ball.linear_velocity.z)
		parts.append(back / speed)
		_say("mur à %.0f m/s : vitesse rendue" % speed, back, "m/s")
	_check(parts[2] > parts[0] and parts[2] < 1.0, "un mur rend plus à une bille rapide, jamais plus que sa vitesse")


func _measure_u_turn() -> void:
	await _start()
	await _swipe(Vector2(0, -100))
	await _wait(0.5)
	var frame_s := await _frame()
	_angles_deg.clear()
	await _swipe(Vector2(0, 200))
	await _wait(4.0)
	var angles := _angles_deg
	var behind := angles.find_custom(func(angle: float) -> bool: return angle > 160.0)
	var fastest := 0.0
	for index in range(1, angles.size()):
		fastest = maxf(fastest, absf(angles[index] - angles[index - 1]) / frame_s)
	_say("demi-tour : angle de la caméra à la fin du geste", angles[roundi(SWIPE_S / frame_s) - 1], "degrés")
	_say("demi-tour : angle de la caméra à la fin", angles[-1], "degrés")
	_say("demi-tour : temps entre le début du geste et 160 degrés", behind * frame_s if behind >= 0 else INF, "s")
	_say("demi-tour : rotation la plus rapide", fastest, "degrés/s")
	_check(behind >= 0, "un demi-tour voulu retourne la caméra")
	_check(fastest < 200.0, "la caméra ne se retourne pas d'un coup")


## A player who wants to come back pulls several times: each pull must speed the ball up, never brake it.
func _measure_repeated_pulls() -> void:
	await _start()
	await _swipe(Vector2(0, 50))
	await _wait(0.25)
	await _swipe(Vector2(0, 50))
	await _wait(0.25)
	var before := _get_velocity()
	await _swipe(Vector2(0, 50))
	_say("trois gestes vers soi : vitesse gagnée au troisième", _get_velocity().dot(before.normalized()) - before.length(), "m/s")
	_check(_get_velocity().dot(before.normalized()) > before.length(), "tirer plusieurs fois vers soi continue d'accélérer")


func _check_same_path() -> void:
	var ends: Array[Vector3] = []
	for run in 2:
		await _start()
		await _swipe(Vector2(20, -100))
		await _swipe(Vector2(120, 30))
		await _swipe(Vector2(-60, -90))
		await _wait(1.0)
		ends.append(_ball.global_position)
	_say("écart entre deux trajets faits des mêmes gestes", ends[0].distance_to(ends[1]) * 1000.0, "mm")
	_check(ends[0].distance_to(ends[1]) < 0.001, "les mêmes gestes donnent le même trajet")


## At 30, 60 and 120 images per second, the finger speaks to the game every 4, 2 and 1 steps of the physics.
func _check_same_speed() -> void:
	var speeds: Array[float] = []
	for steps_per_image: int in [4, 2, 1]:
		await _start()
		var step_count := roundi(SWIPE_S * Engine.physics_ticks_per_second)
		for step in step_count:
			if step % steps_per_image == 0:
				_ball.push(Vector2(0, -100.0 * steps_per_image / step_count))
			await get_tree().physics_frame
		await _wait(USER_REST_S)  # a heavy ball still receives the push
		speeds.append(_get_speed())
	_say("plus grand écart de vitesse entre 30, 60 et 120 images par seconde", (speeds.max() / speeds.min() - 1.0) * 100.0, "%")
	_check(speeds.max() / speeds.min() < 1.03, "le même geste donne la même vitesse à 30, 60 et 120 images par seconde")


func _start() -> void:
	if _world:
		_world.free()
	_world = load("res://principal.tscn").instantiate()
	for child in _world.get_children():
		if child is not RigidBody3D and child is not Camera3D:
			child.free()
	_world.set_script(null)
	_ball = _world.get_node("Bille")
	_camera = _world.get_node("Camera")
	_ball.position = BALL_START
	_camera.position = BALL_START + Vector3(0, 3.5, 7)
	_apply_command_line()
	add_child(_world)
	_touch()
	_add_box(Vector3(FLOOR_SIZE_M, 1, FLOOR_SIZE_M), Vector3(0, -0.5, 0), 0.0)
	await _wait(0.5)


func _apply_command_line() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		assert(parts.size() == 2 and parts[0] in _ball.settings, "réglage inconnu : " + argument)
		_ball.settings.set(parts[0], parts[1].to_float())


func _add_box(size: Vector3, center: Vector3, slant_deg: float) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	body.position = center
	body.rotation_degrees.y = slant_deg
	_world.add_child(body)


## Sent as the phone sends it: once per image, through the same door as the finger.
func _swipe(travel: Vector2) -> void:
	var time_s := 0.0
	while time_s < SWIPE_S - 0.0001:
		var step_s := get_process_delta_time()
		_drag(travel * step_s / SWIPE_S)
		time_s += await _frame()


func _touch() -> void:
	_finger = Vector2.ZERO  # another place rounds the travels in another way
	var event := InputEventScreenTouch.new()
	event.position = _finger
	event.pressed = true
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))


func _drag(travel: Vector2) -> void:
	_finger += travel
	var event := InputEventScreenDrag.new()
	event.position = _finger
	event.relative = travel
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))  # from pixels of the game to those of the window


func _wait(duration_s: float) -> void:
	var time_s := 0.0
	while time_s < duration_s:
		time_s += await _frame()


func _frame() -> float:
	await get_tree().process_frame
	_angles_deg.append(rad_to_deg(absf(angle_difference(0.0, _camera.global_rotation.y))))
	return get_process_delta_time()


func _get_velocity() -> Vector3:
	return Vector3(_ball.linear_velocity.x, 0.0, _ball.linear_velocity.z)


func _get_speed() -> float:
	return _get_velocity().length()


func _say(what: String, value: float, unit: String) -> void:
	print("MESURE %s : %.2f %s" % [what, value, unit])


func _check(is_true: bool, rule: String) -> void:
	if not is_true:
		_failures.append(rule)
