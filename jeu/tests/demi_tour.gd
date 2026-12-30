# The ball that comes back towards the player: a fast one turns the camera while the finger still pulls, a slow one or a bounce does not.
# Sideways, a series of gestures keeps its way while the camera turns.
# godot --headless --path jeu --fixed-fps 60 res://tests/demi_tour.tscn
extends "res://tests/conduite.gd"

const TURN_BEGINS_DEG := 5.0
const BEHIND_DEG := 150.0  # the ball goes away from the camera, at 30 degrees at most
const PULLS := 14
const SMALL_SWIPE_PX := 60.0
const SMALL_SWIPE_S := 0.12


func _ready() -> void:
	await _pull_without_rest("ses gestes", USER_SWIPE_PX, USER_SWIPE_S, USER_REST_S, 2.5)
	await _pull_without_rest("gestes lents", 161.0, 0.2, 0.3, INF)
	await _change_after_u_turn()
	await _leave_wall()
	await _keep_way_sideways()
	await _come_back_slowly()
	await _bounce_without_pull()
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## The finger pulls again and again, as when the user races backwards. No pull may slow the ball down, before, during or after the U-turn.
func _pull_without_rest(title: String, travel_px: float, swipe_s: float, rest_s: float, longest_s: float) -> void:
	await _start()
	var step_s := await _frame()
	_angles_deg.clear()
	var speeds: Array[float] = []
	var least_mps := INF
	for pull in PULLS:
		var before := _ball.linear_velocity.z
		await _swipe(Vector2(0, travel_px), swipe_s)
		await _wait(rest_s)
		speeds.append(_ball.linear_velocity.z)
		least_mps = minf(least_mps, _ball.linear_velocity.z - before)
	var began := _find_angle(TURN_BEGINS_DEG)
	var behind := _find_angle(BEHIND_DEG)
	var fastest := 0.0
	for index in range(1, _angles_deg.size()):
		fastest = maxf(fastest, absf(_angles_deg[index] - _angles_deg[index - 1]) / step_s)
	print("MESURE %s vers soi, sans pause : vitesse après chacun : %s m/s" % [title, " / ".join(speeds.map(func(speed: float) -> String: return "%.1f" % speed))])
	_say("%s vers soi, sans pause : la caméra commence à tourner" % title, began * step_s if began >= 0 else INF, "s")
	_say("%s vers soi, sans pause : la caméra est derrière" % title, behind * step_s if behind >= 0 else INF, "s")
	_say("%s vers soi, sans pause : rotation la plus rapide" % title, fastest, "degrés/s")
	_say("%s vers soi, sans pause : plus petit gain de vitesse d'un geste" % title, least_mps, "m/s")
	_check(behind >= 0, "%s : la caméra se retourne sans attendre une pause" % title)
	_check(behind * step_s < longest_s, "%s : la caméra est derrière en moins de %.1f s" % [title, longest_s])
	_check(fastest < 200.0, "%s : la caméra ne se retourne pas d'un coup" % title)
	_check(least_mps > -0.3, "%s : aucun geste ne freine la bille" % title)


## Once the camera is behind: pushing away speeds the ball up at once, and after a rest a pull brakes it as usual.
func _change_after_u_turn() -> void:
	for has_rest: bool in [false, true]:
		await _start()
		for pull in 8:
			await _swipe(Vector2(0, USER_SWIPE_PX), USER_SWIPE_S)
			await _wait(USER_REST_S)
		if has_rest:
			await _wait(0.5)
		await _wait(0.05)
		var before := _ball.linear_velocity.z
		var rolled_only := before * exp(-_ball.settings.drag_per_s * 0.42)
		await _swipe(Vector2(0, USER_SWIPE_PX * (1.0 if has_rest else -1.0)), USER_SWIPE_S)
		await _wait(0.3)
		var gained := _ball.linear_velocity.z - rolled_only
		_say("après le demi-tour, %s : effet sur la vitesse" % ("0,5 s de repos puis un geste vers soi" if has_rest else "un geste vers l'avant"), gained, "m/s")
		_check(gained < -1.0 if has_rest else gained > 0.5, "après le demi-tour, le geste suit la vue (%s)" % ("vers soi" if has_rest else "vers l'avant"))


## The ball races backwards into a wall: the player now sees the wall ahead, and the next pulls, without any rest, take the ball away from it.
func _leave_wall() -> void:
	await _start()
	_add_box(Vector3(60, 3, WALL_THICKNESS_M), Vector3(0, 1.5, 14), 0.0)
	_angles_deg.clear()
	for pull in PULLS:
		await _swipe(Vector2(0, USER_SWIPE_PX), USER_SWIPE_S)
		await _wait(USER_REST_S)
	var distance := 13.0 - _ball.global_position.z
	_say("mur au bout du recul, gestes vers soi sans pause : distance au mur", distance, "m")
	_check(_angles_deg.max() > BEHIND_DEG, "mur au bout du recul : la caméra s'est retournée")
	_check(distance > 5.0, "mur au bout du recul : les gestes vers soi éloignent la bille du mur")


## The finger slides to the right again and again: the camera comes behind the ball, and the ball still goes where the first gesture asked.
func _keep_way_sideways() -> void:
	await _start()
	_angles_deg.clear()
	for swipe in 5:
		await _swipe(Vector2(USER_SWIPE_PX, 0), USER_SWIPE_S)
		await _wait(USER_REST_S)
	var turned := rad_to_deg(Vector3.RIGHT.angle_to(Vector3(_ball.linear_velocity.x, 0.0, _ball.linear_velocity.z)))
	_say("5 gestes de côté, sans pause : plus grand angle de la caméra", _angles_deg.max(), "degrés")
	_say("5 gestes de côté, sans pause : écart entre la bille et le premier geste", turned, "degrés")
	_check(_angles_deg.max() > 70.0, "gestes de côté : la caméra vient derrière la bille")
	_check(turned < 5.0, "gestes de côté : la bille garde la direction du premier geste")
	await _change_after_sideways()


## Right after them, a gesture forward: its first pixels push where the player looks too, not where the series went.
func _change_after_sideways() -> void:
	var before := Vector3(_ball.linear_velocity.x, 0.0, _ball.linear_velocity.z)
	await _swipe(Vector2(0, -SMALL_SWIPE_PX), SMALL_SWIPE_S)
	await _wait(0.3)
	var aside := absf(before.normalized().cross(Vector3(_ball.linear_velocity.x, 0.0, _ball.linear_velocity.z)).y)
	_say("puis un petit geste vers l'avant : vitesse donnée de côté", aside, "m/s")
	_check(aside < 0.1, "après une série de côté : un geste vers l'avant pousse devant dès ses premiers pixels")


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


func _find_angle(angle_deg: float) -> int:
	return _angles_deg.find_custom(func(angle: float) -> bool: return angle > angle_deg)
