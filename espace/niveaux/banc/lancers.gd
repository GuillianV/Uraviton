# Throws the ball from the lip of the big gap, aside and aslant, in the real game. A hand pushes it past the mast and misses it,
# goes on pushing LATE_S after that, then comes back to touch it. With « sans_doigt » the ball first rolls alone for FREE_S.
# lancers=20 (8 to 16 m/s, aside, up to 8 degrees) or lancers=tout (speeds x places x angles) ; part=1/4 plays one throw in four.
extends Node3D

const LIP := Vector3(14.5, 3.334, -233.3)
const SLOPE := deg_to_rad(10.0)
const FREE_S := 4.0
const LATE_S := 0.5
const BACK_S := 25.0
const EVERY_TICKS := 38
const TOUCHES := 7

var _game: Node3D
var _ball: RigidBody3D
var _travel := Vector2.ZERO
var _speed_at_mast := 0.0
var _far := 0.0
var _aside := 0.0


func _ready() -> void:
	var throws: Array[Vector3] = []  # speed, metres aside, degrees
	if "lancers=tout" in OS.get_cmdline_user_args():
		for speed in range(8, 17, 2):
			for aside: float in [-3.4, -2.0, 0.0, 2.0, 3.4]:
				for turn: float in [-20.0, -15.0, -8.0, 0.0, 8.0, 15.0, 20.0]:
					throws.append(Vector3(speed, aside, turn))
	else:
		for i in 20:
			var side := -1.0 if i % 2 else 1.0
			throws.append(Vector3(8.0 + 8.0 * i / 19.0, side * [1.6, 2.2, 2.8, 3.4][i % 4], [0.0, 4.0, 8.0, -4.0, 6.0][i % 5] * side))
	var is_alone := "sans_doigt" in OS.get_cmdline_user_args()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("part="):
			var part := argument.trim_prefix("part=").split("/")
			var all_throws := throws.duplicate()
			throws.clear()
			for i in range(int(part[0]) - 1, all_throws.size(), int(part[1])):
				throws.append(all_throws[i])
	_game = load("res://niveaux/tutoriel.tscn").instantiate()
	add_child(_game)
	_ball = _game.get_node("Bille")
	var counts := {"touche au premier passage": 0, "rate, puis revient": 0, "ne revient pas": 0, "CHUTE": 0}
	var fastest := 0.0
	var farthest := 0.0
	var widest := 0.0
	for each in throws:
		var said := await _throw(each, is_alone)
		counts[said[0]] += 1
		fastest = maxf(fastest, _speed_at_mast)
		farthest = maxf(farthest, _far)
		widest = maxf(widest, _aside)
		if throws.size() <= 20 or said[0] in ["CHUTE", "ne revient pas"]:
			print("LANCER %4.1f m/s, %4.1f m de cote, %3.0f degres : %s %s" % [each.x, each.y, each.z, said[0], said[1]])
	print("BILAN %d lancers : %s ; a cote du mat a %.1f m/s au plus, jusqu'a %.1f m apres lui et %.1f m de cote" % [throws.size(), counts, fastest, farthest, widest])
	get_tree().quit(0)


func _throw(each: Vector3, is_alone: bool) -> Array:
	var mast: Vector3 = _game.level.finish.place
	var miss := 1.8 + 1.4 * fmod(each.x * 0.37, 1.0)  # metres from the mast, on the side of the throw
	var side := signf(each.y) if each.y != 0.0 else 1.0
	_far = 0.0
	_aside = 0.0
	_speed_at_mast = 0.0
	_game._begin()
	_ball.go_to(LIP + Vector3.RIGHT * each.y)
	_ball._deaf_s = 0.0
	await get_tree().physics_frame
	var way := Vector3(0, sin(SLOPE), -cos(SLOPE)).rotated(Vector3.UP, -deg_to_rad(each.z))
	_ball.linear_velocity = way * each.x
	_ball.angular_velocity = Vector3.UP.cross(way) * each.x / 0.5
	var before := _ball.global_position
	var landed := 0.0
	var passed_at := -1
	var tick := 0
	while tick < 120 * (FREE_S + BACK_S):
		await get_tree().physics_frame
		tick += 1
		var place := _ball.global_position
		if place.distance_to(before) > 1.5:
			return ["CHUTE", "a x %.1f z %.1f apres %.1f s, posee a z %.1f" % [before.x, before.z, tick / 120.0, landed]]
		before = place
		if landed == 0.0 and place.z < -235.0 and place.y < 0.55:
			landed = place.z
		if passed_at < 0 and place.z < mast.z:
			passed_at = tick
			_speed_at_mast = _ball.linear_velocity.length()
		_far = maxf(_far, mast.z - place.z)
		_aside = maxf(_aside, absf(place.x - mast.x))
		if _game._is_finished:
			if passed_at < 0 and not is_alone:
				return ["touche au premier passage", ""]
			return ["rate, puis revient", "%.1f s apres le lacher (posee a z %.1f ; a cote du mat a %.1f m/s ; au plus %.1f m apres lui, %.1f m de cote)" % [tick / 120.0, landed, _speed_at_mast, _far, _aside]]
		if is_alone:
			if tick > 120 * FREE_S:
				_push_to(mast, 5.0, tick)
		elif passed_at < 0 or tick < passed_at + 120 * LATE_S:
			_push_to(Vector3(mast.x + side * miss, 0, minf(mast.z, place.z) - 5.0), 16.0, tick)
		else:
			_push_to(mast, 5.0, tick)
	return ["ne revient pas", "reste a %s" % before]


## A plain hand: a usual flick each 0.32 s, to have this speed toward this place.
func _push_to(goal: Vector3, speed_mps: float, tick: int) -> void:
	var phase := tick % EVERY_TICKS
	if phase == 0:
		var gap := Vector2(goal.x - _ball.global_position.x, goal.z - _ball.global_position.z)
		var missing := gap.normalized() * speed_mps - Vector2(_ball.linear_velocity.x, _ball.linear_velocity.z)
		_travel = (missing / _ball.settings.push_mps_per_pixel).limit_length(290.0).rotated(_ball.camera.get_push_heading())
	if phase < TOUCHES * 2 and phase % 2 == 0:
		_ball.push(_travel / TOUCHES)

