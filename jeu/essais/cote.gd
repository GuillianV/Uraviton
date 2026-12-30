# On a flat floor without walls: a thumb that wants to go aside, then back towards itself. Does the push go where it asks while the camera turns?
# godot --headless --path jeu --fixed-fps 60 res://essais/cote.tscn -- [graines=25] [seul=vue]    # one mode for each program: 50 s for 40 seeds
# « meme »: the same gesture on the screen, again and again. « vue »: each gesture is aimed anew, with what the screen showed 0.25 s before.
extends "res://tests/conduite.gd"

const REACTION_IMAGES := 15
const AIM_DEG := 6.0
const LENGTH_ERROR := 0.12
const PAUSE_SPREAD := 0.15
const PULLS := 5
const RUN_UPS := [0, 2, 6]  # gestures forward before
const ASKED := {"cote": [90.0], "oblique": [60.0], "vers soi": [180.0], "cote puis vers soi": [90.0, 180.0]}  # each one from the way asked just before
const NEAR_DEG := 20.0

var _dice := RandomNumberGenerator.new()
var _views: Array[float] = []
var _tally := {}


func _ready() -> void:
	var seeds := 25
	var modes := ["meme", "vue"]
	for word in OS.get_cmdline_user_args():
		if word.begins_with("graines="):
			seeds = word.get_slice("=", 1).to_int()
		elif word.begins_with("seul="):
			modes = [word.get_slice("=", 1)]
	await _start()
	for mode: String in modes:
		for title: String in ASKED:
			for run_up: int in RUN_UPS:
				for dice in seeds:
					_dice.seed = dice + 1
					await _play(mode, title, run_up, 1.0 if dice % 2 else -1.0)
	for key: String in _tally:
		print("COTE ", JSON.stringify(_tally[key].merged({"cas": key})))
	get_tree().quit()


func _apply_command_line() -> void:
	pass


func _play(mode: String, title: String, run_up: int, side: float) -> void:
	_ball.go_to(BALL_START)
	_ball._deaf_s = 0.0
	_camera.place_behind(0.0)
	_views.clear()
	for pull in run_up:
		await _slide(0.0)
	var wanted := 0.0
	var turns: Array = ASKED[title]
	for number in turns.size():
		wanted = wrapf(wanted + deg_to_rad(turns[number]) * side, -PI, PI)
		var on_screen := angle_difference(_get_view(), wanted)  # counter-clockwise from the top of the screen
		var asked := wanted
		var given := Vector2.ZERO
		var worst := 0.0
		var near_s := -1.0
		var time_s := 0.0
		for pull in PULLS:
			if mode == "vue" and pull > 0:
				on_screen = angle_difference(_get_view(), wanted)
			var told := await _slide(on_screen)
			given += told.push
			worst = maxf(worst, absf(rad_to_deg(angle_difference(atan2(-told.push.x, -told.push.y), asked))))
			time_s += told.seconds
			if near_s < 0.0 and _get_gap(asked) < NEAR_DEG:
				near_s = time_s
		await _look(0.1)
		_note("%s ; %s %d ; élan %d" % [mode, title, number + 1, run_up], {"bille": _get_gap(asked), "poussee": absf(rad_to_deg(angle_difference(atan2(-given.x, -given.y), asked))), "pire": worst, "pres_s": near_s if near_s >= 0.0 else 9.0})


## What the screen showed a moment ago.
func _get_view() -> float:
	return _views[maxi(_views.size() - 1 - REACTION_IMAGES, 0)] if _views else _camera.heading


func _get_gap(asked: float) -> float:
	var speed := _get_velocity()
	return absf(rad_to_deg(angle_difference(atan2(-speed.x, -speed.z), asked)))


## One gesture and the rest after it. The push is told on the ground, as the ball took it.
func _slide(on_screen: float) -> Dictionary:
	var length := USER_SWIPE_PX * maxf(1.0 + _dice.randfn(0.0, LENGTH_ERROR), 0.3)
	var way := Vector2.UP.rotated(-(on_screen + deg_to_rad(_dice.randfn(0.0, AIM_DEG))))
	var images := roundi(USER_SWIPE_S * 60.0)
	var push := Vector2.ZERO
	for image in images:
		var step := way * length / images
		_ball.push(step)
		await _look(1.0 / 60.0)
		push += step.rotated(-_camera.get_push_heading())
	var rest_s := USER_REST_S * exp(_dice.randfn(0.0, PAUSE_SPREAD))
	await _look(rest_s)
	return {"push": push, "seconds": USER_SWIPE_S + rest_s}


func _look(duration_s: float) -> void:
	for image in roundi(duration_s * 60.0):
		await _frame()
		_views.append(_camera.heading)


func _note(key: String, values: Dictionary) -> void:
	var kept: Dictionary = _tally.get_or_add(key, {})
	for name: String in values:
		kept.get_or_add(name, []).append(snappedf(values[name], 0.01))
