# The ball that comes back towards the player: a fast one turns the camera while the finger still pulls, a slow one or a bounce does not.
# After the U-turn, the same pulls bring it back. To one side, backwards or not, the ball turns as long as the finger slides that way.
# godot --headless --path jeu --fixed-fps 60 res://tests/demi_tour.tscn
extends "res://tests/conduite.gd"

const TURN_BEGINS_DEG := 5.0
const BEHIND_DEG := 150.0  # the ball goes away from the camera, at 30 degrees at most
const PULLS := 14
const MOST_PULLS := 30  # for two U-turns
const SIDE_SWIPES := 10
const LEANING_PULLS_DEG: Array[float] = [30.0, 45.0]  # from the bottom of the screen: the user leans from 34 to 47
const SMALLEST_TURN_DEG := 10.0  # for one gesture sideways
const MOST_ASIDE_MPS := 4.0
const SMALL_SWIPE_PX := 60.0
const SMALL_SWIPE_S := 0.12


func _ready() -> void:
	await _pull_without_rest("ses gestes", USER_SWIPE_PX, USER_SWIPE_S, USER_REST_S, 2.5)
	await _pull_without_rest("gestes lents", 161.0, 0.2, 0.3, INF)
	await _change_after_u_turn()
	await _leave_wall()
	for side: float in [1.0, -1.0]:
		await _keep_turning("de côté", Vector2(side, 0.0))
		for leaning_deg in LEANING_PULLS_DEG:
			await _keep_turning("vers soi, %.0f degrés de biais" % leaning_deg, Vector2.DOWN.rotated(-side * deg_to_rad(leaning_deg)))
	await _come_back_slowly()
	await _bounce_without_pull()
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## The finger pulls again and again, as when the user races backwards: the ball makes a U-turn, then another one. No pull may slow it down before or during the first.
## Then the pulls are towards the player in the new view: they brake the ball and bring it back almost on its line, with the camera behind it.
func _pull_without_rest(title: String, travel_px: float, swipe_s: float, rest_s: float, longest_s: float) -> void:
	title += " vers soi, sans pause"
	await _start()
	var step_s := await _frame()
	_angles_deg.clear()
	var speeds: Array[float] = []
	var least_mps := INF
	var aside_mps := 0.0
	var behind := -1
	var is_back := false
	while speeds.size() < MOST_PULLS and not is_back:
		var before := _ball.linear_velocity.z
		await _swipe(Vector2(0, travel_px), swipe_s)
		await _wait(rest_s)
		speeds.append(_ball.linear_velocity.z)
		if behind < 0:
			least_mps = minf(least_mps, _ball.linear_velocity.z - before)
			behind = _find_angle(BEHIND_DEG)
		aside_mps = maxf(aside_mps, absf(_ball.linear_velocity.x))
		is_back = behind >= 0 and _angles_deg[-1] < 180.0 - BEHIND_DEG and _ball.linear_velocity.z < 0.0
	var began := _find_angle(TURN_BEGINS_DEG)
	var fastest := 0.0
	for index in range(1, _angles_deg.size()):
		fastest = maxf(fastest, absf(_angles_deg[index] - _angles_deg[index - 1]) / step_s)
	print("MESURE %s : vitesse après chacun : %s m/s" % [title, " / ".join(speeds.map(func(speed: float) -> String: return "%.1f" % speed))])
	_say("%s : la caméra commence à tourner" % title, began * step_s if began >= 0 else INF, "s")
	_say("%s : la caméra est derrière" % title, behind * step_s if behind >= 0 else INF, "s")
	_say("%s : second demi-tour fini" % title, _angles_deg.size() * step_s if is_back else INF, "s")
	_say("%s : rotation la plus rapide" % title, fastest, "degrés/s")
	_say("%s : plus petit gain de vitesse d'un geste, premier demi-tour" % title, least_mps, "m/s")
	_say("%s : plus grande vitesse de côté" % title, aside_mps, "m/s")
	_check(behind >= 0, "%s : la caméra se retourne sans attendre une pause" % title)
	_check(behind * step_s < longest_s, "%s : la caméra est derrière en moins de %.1f s" % [title, longest_s])
	_check(fastest < 200.0, "%s : la caméra ne se retourne pas d'un coup" % title)
	_check(least_mps > -0.3, "%s : aucun geste ne freine la bille avant la fin du premier demi-tour" % title)
	_check(is_back, "%s : les gestes suivants refont demi-tour" % title)
	_check(aside_mps < MOST_ASIDE_MPS, "%s : les demi-tours sont nets" % title)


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


## The finger slides to one side again and again, sideways or leaning backwards: the ball turns to that side with each gesture, past a U-turn, and never the other way.
func _keep_turning(kind: String, way: Vector2) -> void:
	var side := signf(way.x)
	var title := "gestes %s, à %s, sans pause" % [kind, "droite" if side > 0.0 else "gauche"]
	await _start()
	await _swipe(Vector2(0, -USER_SWIPE_PX), USER_SWIPE_S)
	await _wait(USER_REST_S)
	var turned_deg := 0.0
	var turns := PackedStringArray()
	var least_deg := INF
	for swipe in SIDE_SWIPES:
		var before_deg := turned_deg
		for part: Array in [[way * USER_SWIPE_PX, USER_SWIPE_S], [Vector2.ZERO, USER_REST_S]]:
			var time_s := 0.0
			while time_s < part[1] - 0.0001:
				var rolled := _get_velocity()
				_drag(part[0] * get_process_delta_time() / part[1])
				time_s += await _frame()
				turned_deg -= side * rad_to_deg(rolled.signed_angle_to(_get_velocity(), Vector3.UP))
		turns.append("%.0f" % turned_deg)
		least_deg = minf(least_deg, turned_deg - before_deg)
	print("MESURE %s : la bille a tourné, après chacun, de %s degrés" % [title, " / ".join(turns)])
	_check(turned_deg > 180.0, "%s : la bille tourne de plus de 180 degrés" % title)
	_check(least_deg > SMALLEST_TURN_DEG, "%s : chaque geste la fait encore tourner" % title)
	await _change_after_sideways()


## Right after them, a gesture forward: from its first pixels it pushes where the player looks, give or take what the view turns meanwhile.
func _change_after_sideways() -> void:
	var largest_deg := 0.0
	var time_s := 0.0
	while time_s < SMALL_SWIPE_S - 0.0001:
		_drag(Vector2(0, -SMALL_SWIPE_PX) * get_process_delta_time() / SMALL_SWIPE_S)
		time_s += await _frame()
		largest_deg = maxf(largest_deg, rad_to_deg(absf(angle_difference(_camera.heading, _camera.get_push_heading()))))
	_say("puis un petit geste vers l'avant : plus grand écart entre la poussée et la vue", largest_deg, "degrés")
	_check(largest_deg < 20.0, "après une série de côté : un geste vers l'avant pousse où le joueur regarde")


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
