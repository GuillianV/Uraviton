# The ball goes where the finger slides, as the player sees it at that instant: camera still or turning, whatever the finger did before.
# The camera: a ball that comes back fast turns it while the finger still pulls, never at once; a slow one or a bounce does not.
# godot --headless --path jeu --fixed-fps 60 res://tests/demi_tour.tscn
extends "res://tests/conduite.gd"

const DIRECTIONS := 8
const PUSH_PX := 20.0
const LARGEST_GAP_DEG := 1.0
const TURNING_FROM_DEG := 45.0  # there, a U-turn is in full swing
const BEHIND_DEG := 150.0  # the ball goes away from the camera, at 30 degrees at most


func _ready() -> void:
	await _push_every_way("caméra immobile", false)
	await _push_every_way("caméra qui tourne", true)
	await _turn_back()
	await _come_back_slowly()
	await _bounce_without_pull()
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## The speed gained at the next step of the physics, alone: no brake, no help to turn, nothing left of the gestures before.
func _push_every_way(title: String, is_turning: bool) -> void:
	var largest_deg := 0.0
	var slowest := INF
	for direction in DIRECTIONS:
		await _start()
		_ball.settings.drag_per_s = 0.0
		_ball.settings.rolling_brake_mps2 = 0.0
		_ball.settings.turn_strength = 1.0
		if is_turning:
			await _pull_until(TURNING_FROM_DEG)
		await get_tree().physics_frame
		_ball._waiting_travel = Vector2.ZERO
		_ball._coming_push = Vector3.ZERO
		var finger := Vector2.UP.rotated(direction * TAU / DIRECTIONS)
		var seen: float = _camera.heading
		var before := _get_velocity()
		_ball.push(finger * PUSH_PX)
		await get_tree().physics_frame
		var gained := _get_velocity() - before
		var wanted := Vector3(finger.x, 0.0, finger.y).rotated(Vector3.UP, seen)
		largest_deg = maxf(largest_deg, rad_to_deg(gained.angle_to(wanted)) if gained else 180.0)
		slowest = minf(slowest, rad_to_deg(absf(angle_difference(seen, _camera.heading))) * Engine.physics_ticks_per_second)
	_say("%s, huit directions : plus grand écart entre le doigt et la vitesse gagnée" % title, largest_deg, "degrés")
	_say("%s : rotation la plus lente pendant l'essai" % title, slowest, "degrés/s")
	_check(largest_deg < LARGEST_GAP_DEG, "%s : la bille va où le doigt glisse, au pas suivant" % title)
	_check(slowest > 50.0 if is_turning else slowest < 0.1, "%s : l'essai se fait bien ainsi" % title)


## His gestures towards himself, without a rest. False if the camera never turned so far.
func _pull_until(angle_deg: float) -> bool:
	_angles_deg.clear()
	var time_s := 0.0
	while time_s < 5.0:
		if fmod(time_s, USER_SWIPE_S + USER_REST_S) < USER_SWIPE_S - 0.0001:
			_drag(Vector2(0, USER_SWIPE_PX) * get_process_delta_time() / USER_SWIPE_S)
		time_s += await _frame()
		if _angles_deg[-1] > angle_deg:
			return true
	return false


## He pulls until the camera turns, then lets the ball roll: it ends behind the ball, without a jump.
func _turn_back() -> void:
	await _start()
	var step_s := await _frame()
	var is_turned := await _pull_until(TURNING_FROM_DEG)
	var fastest := 0.0
	await _wait(1.5)
	for index in range(1, _angles_deg.size()):
		fastest = maxf(fastest, absf(_angles_deg[index] - _angles_deg[index - 1]) / step_s)
	_say("demi-tour : angle de la caméra à la fin", _angles_deg[-1], "degrés")
	_say("demi-tour : rotation la plus rapide", fastest, "degrés/s")
	_check(is_turned, "demi-tour : la caméra se retourne sans attendre une pause")
	_check(_angles_deg[-1] > BEHIND_DEG, "demi-tour : la caméra finit derrière la bille")
	_check(fastest < 200.0, "demi-tour : la caméra ne se retourne pas d'un coup")


## One small gesture, then two, with rests: the ball comes back a little and the camera stays.
func _come_back_slowly() -> void:
	await _start()
	_angles_deg.clear()
	var fastest := 0.0
	for travel_px: float in [100.0, 200.0, 200.0]:
		await _swipe(Vector2(0, travel_px))
		for image in 60:
			await _frame()
			fastest = maxf(fastest, _ball.linear_velocity.z)
	_say("petits reculs : vitesse la plus haute", fastest, "m/s")
	_say("petits reculs : plus grand angle de la caméra", _angles_deg.max(), "degrés")
	_check(fastest > 1.8, "le petit recul est assez rapide pour que l'essai compte")
	_check(_angles_deg.max() < 1.0, "petits reculs : la caméra reste")


## Faster than the speed that turns the camera, but the finger never asked for it.
func _bounce_without_pull() -> void:
	await _start()
	_ball.settings.wall_bounce = 0.95
	_add_box(Vector3(60, 3, WALL_THICKNESS_M), Vector3(0, 1.5, -30), 0.0)
	_angles_deg.clear()
	while _ball.global_position.z > -24.0:
		await _swipe(Vector2(0, -USER_SWIPE_PX), USER_SWIPE_S)
		await _wait(USER_REST_S)
	var fastest := 0.0
	for image in 300:
		await _frame()
		fastest = maxf(fastest, _ball.linear_velocity.z)
	_say("rebond sans geste vers soi : vitesse vers l'arrière", fastest, "m/s")
	_say("rebond sans geste vers soi : plus grand angle de la caméra", _angles_deg.max(), "degrés")
	_check(fastest > 5.0, "le rebond est assez rapide pour que l'essai compte")
	_check(_angles_deg.max() < 1.0, "rebond : la caméra reste")
