# The simulated thumb. It follows a list of points, sees late, aims badly, flicks, and keeps the finger down where the path is narrow.
# Where each value comes from: docs/testeur/robot.md
extends RefCounted

const TOUCHES_PER_S := 60.0
const FASTEST_FINGER_PX_PER_S := 3500.0
const SMALLEST_FIX_PX := 40.0  # near the void, small swipes are worth it
const DECISION_TOUCHES := 6  # finger down, it changes its mind every 0.1 s
const NARROW_M := 3.6  # void to void
const SIDE_STEP_M := 0.5
const PANIC_AFTER_S := 3.0
const ALIGNED_DEG := 30.0
const ENTRY_PART := 0.6  # of the narrow speed, until the ball is aligned with the narrow path
const VOID_AHEAD_S := 0.5
const WALL_REACH_M := 14.0
const AIRBORNE_M := 1.5  # above the path: it judges the ground there, not at its own height
const BENDS_M: Array[float] = [3.0, 6.0, 12.0]  # a corner, a curve, a long curve
const CAUTION := 0.8  # its speed after each fall at the same place, a jump excepted
const LEAST_CAUTION := 0.45
const FALL_NEAR_M := 4.0
const COMING_BACK_MPS := 6.0  # to a mast it missed: slowly, to touch it this time
const MAST_SEEN_M := 50.0  # from here it aims at the mast instead of pushing with all its strength
const JUMP_STRAIGHT_DEG := 35.0  # the run-up begins when the way to the hole is about straight

const PROFILES := {
	"debutant": {"reaction_s": 0.35, "foresight": 0.5, "aim_deg": 15.0, "length_error": 0.35, "mistakes": 0.05, "shortest_px": 120.0, "longest_px": 380.0,
		"flick_mps": 11.0, "flick_spread_mps": 3.0, "narrow_mps": 7.0, "jump_mps": 14.0, "turn_mps2": 8.0, "swipe_s": 0.15, "pause_s": 0.24, "hold_part": 0.1, "long_part": 0.0,
		"seen_m": 18.0, "look_s": 0.45, "braking_mps2": 9.0, "longest_spread_px": 70.0, "pause_spread": 0.4, "swipe_spread": 0.35, "leans_on_walls": 0.0},
	"habitue": {"reaction_s": 0.25, "foresight": 0.8, "aim_deg": 10.0, "length_error": 0.25, "mistakes": 0.02, "shortest_px": 120.0, "longest_px": 480.0,
		"flick_mps": 13.0, "flick_spread_mps": 2.5, "narrow_mps": 8.0, "jump_mps": 17.0, "turn_mps2": 8.0, "swipe_s": 0.14, "pause_s": 0.16, "hold_part": 0.15, "long_part": 0.0,
		"seen_m": 18.0, "look_s": 0.45, "braking_mps2": 9.0, "longest_spread_px": 70.0, "pause_spread": 0.4, "swipe_spread": 0.35, "leans_on_walls": 0.0},
	"bon": {"reaction_s": 0.2, "foresight": 1.0, "aim_deg": 6.0, "length_error": 0.12, "mistakes": 0.005, "shortest_px": 80.0, "longest_px": 520.0,
		"flick_mps": 14.0, "flick_spread_mps": 1.5, "narrow_mps": 9.0, "jump_mps": 17.0, "turn_mps2": 9.0, "swipe_s": 0.13, "pause_s": 0.15, "hold_part": 0.15, "long_part": 0.0,
		"seen_m": 18.0, "look_s": 0.45, "braking_mps2": 9.0, "longest_spread_px": 70.0, "pause_spread": 0.4, "swipe_spread": 0.35, "leans_on_walls": 0.0},
	# The user in version 6: full swipes, hardly any braking, the walls turn the ball. With no corner in sight, longer and straighter swipes.
	"rapide": {"reaction_s": 0.25, "foresight": 0.9, "aim_deg": 6.0, "length_error": 0.12, "mistakes": 0.005, "shortest_px": 150.0, "longest_px": 370.0,
		"flick_mps": 35.0, "flick_spread_mps": 2.0, "narrow_mps": 35.0, "jump_mps": 35.0, "turn_mps2": 30.0, "swipe_s": 0.12, "pause_s": 0.14, "hold_part": 0.0, "long_part": 0.0,
		"seen_m": 32.0, "look_s": 0.8, "braking_mps2": 9.0, "longest_spread_px": 75.0, "pause_spread": 0.15, "swipe_spread": 0.15, "leans_on_walls": 1.0,
		"straight_mps": 50.0, "straight_px": 460.0, "side_part": 0.54},
}

var screen_px := Vector2(360, 600)  # the longest slide across, and up or down
var finger_area := Rect2(20, 60, 350, 580)
var profile: Dictionary
var is_down := false
var finger := Vector2.ZERO
var is_panicking := false
var is_narrow := false
var is_coming_back := false  # it missed the mast, the last point of the path
var is_jumping := false  # the path crosses a hole ahead: it takes a run-up

var _dice: RandomNumberGenerator
var _ball: RigidBody3D
var _path: Array[Vector3] = []
var _is_dense := false  # points of a level, every 2 m; otherwise places far from each other
var _coming := Vector2.ZERO  # what the thumb gave and a heavy ball has not taken yet
var _given := Vector2.ZERO  # pixels of the last touches, until the ball says which way they pushed
var _leg := 0  # going from _path[_leg] to _path[_leg + 1]
var _along := 0.0
var _touch := 0
var _falls: Array[Vector2] = []  # where it fell in this game: it remembers
var _seen: Array[Dictionary] = []
var _swipe: Array[Vector2] = []
var _rest := 0
var _is_straight := false  # nothing turns ahead: it pushes with all its strength
var _hold_left := 0
var _hold_step := Vector2.ZERO
var _is_holding := false
var _was_narrow := false
var _wants_hold := false
var _best := 0.0
var _best_touch := 0
var _panic_from := Vector3.ZERO
var _last_gap_m := 0.0


func setup(name: String, dice: RandomNumberGenerator, ball: RigidBody3D) -> void:
	profile = PROFILES[name].duplicate()
	profile.thumb_mps_per_pixel = 0.0  # what it believes one pixel gives. 0: it knows the ball. Give the old value for a thumb not used to a new push yet
	profile.sees_view = 0.0  # 1: it aims with what the screen shows, as a player does. 2: it also expects the view to go on turning. 0: it knows which way the push will go
	_dice = dice
	_ball = ball
	_rest = roundi(profile.reaction_s * TOUCHES_PER_S)


func set_path(points: Array[Vector3], is_dense := false) -> void:
	_path = points
	_is_dense = is_dense
	_leg = 0
	_along = 0.0
	_reset_progress()


## Another way from where the ball is: it slid to the other side of a wall.
func change_path(points: Array[Vector3]) -> void:
	set_path(points, true)
	var best := INF
	for leg in points.size() - 1:
		var gap := Geometry3D.get_closest_point_to_segment(_ball.global_position, points[leg], points[leg + 1]).distance_to(_ball.global_position)
		if gap < best:
			best = gap
			_leg = leg
	_reset_progress()


func is_walled_off() -> bool:
	var place := _ball.global_position
	var ahead := _get_ahead(4.0)
	var ray := PhysicsRayQueryParameters3D.create(place, Vector3(ahead.x, place.y, ahead.y), 1, [_ball.get_rid()])
	return not _ball.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func add_point(point: Vector3) -> void:
	_path.append(point)


func get_last_leg() -> bool:
	return _leg >= _path.size() - 2


func get_legs_left() -> int:
	return _path.size() - 1 - _leg


func get_distance_to_end() -> float:
	return _flat(_ball.global_position).distance_to(_flat(_path[-1]))


func get_stuck_s() -> float:
	return (_touch - _best_touch) / TOUCHES_PER_S


func remember_fall(place: Vector2) -> void:
	_falls.append(place)


## After a fall: it takes the path again from the closest leg already seen.
func find_leg_again() -> void:
	var best := INF
	for leg in mini(_leg + 1, _path.size() - 1):
		var gap := Geometry3D.get_closest_point_to_segment(_ball.global_position, _path[leg], _path[leg + 1]).distance_to(_ball.global_position)
		if gap < best:
			best = gap
			_leg = leg
	_coming = Vector2.ZERO
	_given = Vector2.ZERO
	is_coming_back = false
	_reset_progress()


## It went past the mast: it turns round and aims at it from where the ball is.
func come_back_to_end() -> void:
	is_coming_back = true
	_leg = _path.size() - 2
	_reset_progress()


## One touch of the screen, 60 per second: how far the finger slides, in pixels.
func play() -> Vector2:
	_touch += 1
	_note_push()
	_seen.append({"place": _ball.global_position, "speed": _flat(_ball.linear_velocity), "heading": _ball.camera.heading if profile.sees_view > 0.0 else _ball.camera.get_push_heading(), "coming": _coming, "push": Vector2.ZERO})
	_coming *= exp(-1.0 / TOUCHES_PER_S / maxf(_ball.settings.push_spread_s, 0.001))
	if _seen.size() > roundi(profile.reaction_s * TOUCHES_PER_S) + 1:
		_seen.pop_front()
	_follow()
	if _rest > 0:
		_rest -= 1
		return Vector2.ZERO
	if not is_down:
		_put_finger()
		if not is_down:
			return Vector2.ZERO
	var travel := _hold() if _is_holding else _swipe.pop_front() as Vector2
	finger += travel
	var ended := _hold_left <= 0 if _is_holding else _swipe.is_empty()
	if ended or (_is_holding and not finger_area.has_point(finger)):
		_lift()
	_given += travel
	return travel


## Which way the last touches really pushed. The ball chooses it after them, and can keep the first pixels of a gesture (is_holding):
## read before, it is still the way of the series, and the thumb is wrong about the speed of the ball.
func _note_push() -> void:
	if not _given or _ball.get("is_holding"):
		return
	var push := _given.rotated(-_ball.camera.get_push_heading()) * _get_mps_per_pixel()
	_given = Vector2.ZERO
	_seen[-1].push = push
	_coming += push * (1.0 - _ball.settings.push_direct_part)


func _get_mps_per_pixel() -> float:
	return profile.thumb_mps_per_pixel if profile.thumb_mps_per_pixel > 0.0 else _ball.settings.push_mps_per_pixel


func _lift() -> void:
	is_down = false
	_is_holding = false
	_swipe.clear()
	_rest = maxi(7, roundi(profile.pause_s * TOUCHES_PER_S * exp(_dice.randfn(0.0, profile.pause_spread))) - 1)


# --- What it knows

func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Where the ball should be now, from what was seen a moment ago and what the thumb did since.
func _guess() -> Dictionary:
	var seen := _seen[0]
	var late_s: float = (_seen.size() - 1) / TOUCHES_PER_S * profile.foresight
	var speed: Vector2 = seen.speed + seen.coming * profile.foresight
	for moment in _seen:
		speed += moment.push * profile.foresight
	speed = speed.limit_length(_ball.settings.max_speed_mps) * exp(-_ball.settings.drag_per_s * late_s)
	var heading: float = seen.heading
	if profile.sees_view > 1.0 and _seen.size() > 1:
		heading += angle_difference(seen.heading, _seen[1].heading) * TOUCHES_PER_S * late_s
	return {"place": _flat(seen.place) + (seen.speed + speed) / 2.0 * late_s, "speed": speed, "heading": heading, "y": _get_floor_y(seen.place)}


## High in the air, the ground to look for is that of the path.
func _get_floor_y(place: Vector3) -> float:
	if not _is_dense:
		return place.y
	var path_y := _get_place_ahead(0.0).y
	return path_y if place.y > path_y + AIRBORNE_M else place.y


func _follow() -> void:
	if _path.size() < 2:
		return
	var place := _flat(_seen[0].place)
	if _is_dense:
		_find_nearest_leg(_seen[0].place)
	for _again in 0 if _is_dense else 2:
		var from := _flat(_path[_leg])
		var way := _flat(_path[_leg + 1]) - from
		_along = clampf((place - from).dot(way.normalized()), 0.0, way.length())
		var is_close := place.distance_to(from + way) < 1.5 or (_along >= way.length() - 0.8 and place.distance_to(from + way) < 3.0)
		if is_close and _leg < _path.size() - 2:
			_leg += 1
		else:
			break
	var score := _leg * 1000.0 + _along
	# Past the mast, the ball first goes further away: only a ball that stays where it is makes no progress.
	var has_moved := is_coming_back and absf(place.distance_to(_flat(_path[-1])) - _last_gap_m) > 0.7
	if has_moved:
		_last_gap_m = place.distance_to(_flat(_path[-1]))
	if score > _best + 0.7 or has_moved:
		_best = score
		_best_touch = _touch
		is_panicking = false
	elif not is_panicking and get_stuck_s() > PANIC_AFTER_S:
		is_panicking = true
		_panic_from = _seen[0].place
	if is_panicking and _seen[0].place.distance_to(_panic_from) > 3.0:
		_reset_progress()


## Never back, and not further than what is on the screen.
func _find_nearest_leg(place: Vector3) -> void:
	var best := INF
	var seen_m := 0.0
	for leg in range(_leg, _path.size() - 1):
		var gap := Geometry3D.get_closest_point_to_segment(place, _path[leg], _path[leg + 1]).distance_to(place)
		if gap < best - 0.01:
			best = gap
			_leg = leg
		seen_m += _path[leg].distance_to(_path[leg + 1])
		if seen_m > profile.seen_m / 2.0:
			break
	var way := _flat(_path[_leg + 1]) - _flat(_path[_leg])
	_along = clampf((_flat(place) - _flat(_path[_leg])).dot(way.normalized()), 0.0, way.length())


func _reset_progress() -> void:
	_best = _leg * 1000.0 - 1.0
	_best_touch = _touch
	is_panicking = false


## The point of the path this far ahead of the ball.
func _get_ahead(distance: float) -> Vector2:
	return _flat(_get_place_ahead(distance))


func _get_place_ahead(distance: float) -> Vector3:
	var leg := _leg
	var along := _along + distance
	while true:
		var length := _flat(_path[leg]).distance_to(_flat(_path[leg + 1]))
		if along <= length or leg == _path.size() - 2:
			return _path[leg].lerp(_path[leg + 1], clampf(along / maxf(length, 0.01), 0.0, 1.0))
		along -= length
		leg += 1
	return Vector3.ZERO


## How far ahead the path crosses a hole, and how far the ground begins again. Empty: none on the screen, or not straight ahead.
func _find_hole(place: Vector2) -> Dictionary:
	if not _is_dense:
		return {}
	var from_m := -1.0
	var ahead := 0.0
	while ahead < profile.seen_m:
		var point := _get_place_ahead(ahead)
		var is_hole := not _has_ground(_flat(point), point.y)
		if is_hole and from_m < 0.0:
			from_m = ahead
		elif not is_hole and from_m >= 0.0:
			var way := _flat(point) - place
			var last := _get_ahead(ahead) - _get_ahead(maxf(from_m - 2.0, 0.0))
			return {"from_m": from_m, "to_m": ahead} if absf(rad_to_deg(way.angle_to(last))) < JUMP_STRAIGHT_DEG else {}
		ahead += 0.5
	return {}


## The speed at which the next corners can be taken: the ball may use the width of the ground.
func _get_corner_mps() -> float:
	var slowest := INF
	for ahead in range(0, int(profile.seen_m), 2):
		var place := _get_place_ahead(ahead)
		var before := (_get_ahead(ahead) - _get_ahead(ahead - 2.0)) if ahead > 0 else _get_ahead(1.0) - _get_ahead(0.0)
		if not _has_ground(_flat(place), place.y):
			continue
		var room := -1.0
		for bend: float in BENDS_M:
			var after := _get_ahead(ahead + bend + 1.0) - _get_ahead(ahead + bend)
			var turn := absf(before.angle_to(after))
			if turn < 0.2 or before.length() < 0.1 or after.length() < 0.1:
				continue
			if room < 0.0:
				room = maxf(_get_width(_flat(place), before.normalized(), place.y) / 2.0 - 0.5, 0.4)
			if profile.leans_on_walls and _has_wall(place, before.normalized()):
				break
			var radius := room / (1.0 - cos(minf(turn, PI / 2.0) / 2.0)) + (bend / turn if _is_dense else 0.0) * 0.5
			slowest = minf(slowest, sqrt(profile.turn_mps2 * radius + 2.0 * profile.braking_mps2 * maxf(ahead - 1.0, 0.0)))
	return slowest


## A ball that does not turn here meets a wall, not the void.
func _has_wall(place: Vector3, way: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(place, place + Vector3(way.x, 0.0, way.y) * WALL_REACH_M, 1, [_ball.get_rid()])
	return not _ball.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _get_caution() -> float:
	var caution := 1.0
	for fall in _falls:
		for ahead: float in [0.0, 4.0, 8.0]:
			if _get_ahead(ahead).distance_to(fall) < FALL_NEAR_M:
				caution *= CAUTION
				break
	return maxf(caution, LEAST_CAUTION)


func _has_ground(place: Vector2, y: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(place.x, y + 2.5, place.y), Vector3(place.x, y - 3.0, place.y), 1, [_ball.get_rid()])
	return not _ball.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


func _runs_to_void() -> bool:
	var guess := _guess()
	return not _has_ground(guess.place + guess.speed * VOID_AHEAD_S, guess.y)


func _get_width(place: Vector2, way: Vector2, y: float) -> float:
	var width := 0.0
	for side: float in [-1.0, 1.0]:
		var reach := SIDE_STEP_M
		while reach < 3.0 and _has_ground(place + way.orthogonal() * side * reach, y):
			reach += SIDE_STEP_M
		width += reach
	return width


func _sees_narrow(guess: Dictionary) -> bool:
	for ahead_s: float in [0.0, 0.35, 0.7]:
		var distance: float = ahead_s * maxf(guess.speed.length(), 3.0)
		var place := _get_ahead(distance)
		var way := (_get_ahead(distance + 0.5) - place).normalized()
		if way != Vector2.ZERO and _has_ground(place, guess.y) and _get_width(place, way, guess.y) < NARROW_M:
			return true
	return false


## Does not aim across the void, except where the path itself jumps.
func _choose_target(guess: Dictionary) -> Vector2:
	var hole := _find_hole(guess.place)
	is_jumping = not hole.is_empty()
	if _aims_at_mast():
		return _flat(_path[-1])
	if is_jumping and (hole.from_m < 6.0 or _is_line_on_ground(guess.place, _get_ahead(hole.from_m - 1.0), guess.y)):
		return _get_ahead(hole.to_m + 1.0)
	var far: float = (1.2 + 0.25 * guess.speed.length()) if is_narrow else (2.0 + profile.look_s * guess.speed.length())
	for part: float in [1.0, 0.7, 0.45]:
		var target := _get_ahead(far * part)
		if _is_line_on_ground(guess.place, target, guess.y):
			return target
	return _get_ahead(far * 0.45)


## The user looks at the mast from the last top, holes or not.
func _aims_at_mast() -> bool:
	return profile.has("side_part") and not is_coming_back and get_distance_to_end() < MAST_SEEN_M


func _is_line_on_ground(from: Vector2, to: Vector2, y: float) -> bool:
	var steps := ceili(from.distance_to(to) / 0.7)
	var side := (to - from).normalized().orthogonal() * 0.3
	for step in range(1, steps + 1):
		var place := from.lerp(to, float(step) / steps)
		if not _has_ground(place + side, y) or not _has_ground(place - side, y):
			return false
	return true


# --- What it does

func _put_finger() -> void:
	var guess := _guess()
	is_narrow = not is_panicking and _sees_narrow(guess)
	if is_narrow and not _was_narrow:
		_wants_hold = _dice.randf() < profile.hold_part
	_was_narrow = is_narrow
	if is_panicking:
		_start_swipe(Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(80.0, profile.longest_px))
	elif _dice.randf() < profile.mistakes:
		_start_swipe(Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(40.0, 200.0))
	elif is_narrow and _wants_hold or _dice.randf() < profile.long_part:
		_is_holding = true
		is_down = true
		_hold_left = roundi(_dice.randf_range(0.4, 0.8) * TOUCHES_PER_S)
		_hold_step = Vector2.ZERO
		finger = _choose_finger_place(Vector2.ZERO)
	else:
		_start_swipe(_get_missing(guess) / _get_mps_per_pixel())


## The speed to add, as the finger should slide it, with the errors of the thumb.
func _get_missing(guess: Dictionary) -> Vector2:
	var way: Vector2 = (_choose_target(guess) - guess.place).normalized()
	var wanted_mps: float = _dice.randfn(profile.flick_mps, profile.flick_spread_mps)
	_is_straight = profile.has("straight_mps") and get_distance_to_end() > MAST_SEEN_M and _get_corner_mps() > profile.flick_mps
	if _is_straight:
		wanted_mps = profile.straight_mps
	elif is_jumping:
		wanted_mps = profile.jump_mps
	else:
		wanted_mps = minf(wanted_mps, _get_corner_mps())
		if is_coming_back:
			wanted_mps = minf(wanted_mps, COMING_BACK_MPS)
		if is_narrow:
			wanted_mps = minf(wanted_mps, profile.narrow_mps)
			if guess.speed.length() > 1.0 and absf(rad_to_deg(guess.speed.angle_to(way))) > ALIGNED_DEG:
				wanted_mps *= ENTRY_PART
		if _is_dense:
			wanted_mps *= _get_caution()
	var lack: Vector2 = way * maxf(wanted_mps, 2.0) - guess.speed
	if _aims_at_mast() and guess.speed.length() > _ball.settings.turn_full_from_mps:
		# The ball takes a push from the side more strongly (turn_strength): the user corrects little here.
		var along: Vector2 = lack.project(guess.speed)
		lack = along + (lack - along) * profile.side_part
	var missing: Vector2 = lack.rotated(guess.heading)
	return missing.rotated(deg_to_rad(_dice.randfn(0.0, profile.aim_deg))) * maxf(0.2, _dice.randfn(1.0, profile.length_error))


func _start_swipe(travel: Vector2) -> void:
	var longest_px: float = profile.straight_px if _is_straight else profile.longest_px
	travel = travel.limit_length(maxf(150.0, _dice.randfn(longest_px, profile.longest_spread_px)))
	travel *= minf(1.0, minf(screen_px.x / maxf(absf(travel.x), 1.0), screen_px.y / maxf(absf(travel.y), 1.0)))
	if travel.length() < (SMALLEST_FIX_PX if is_narrow or is_coming_back or _runs_to_void() else profile.shortest_px):
		_rest = 4
		return
	var touches := clampi(roundi(profile.swipe_s * TOUCHES_PER_S * exp(_dice.randfn(0.0, profile.swipe_spread))), 6, 24)
	finger = _choose_finger_place(travel)
	is_down = true
	var done := 0.0
	for touch in touches:
		var part := (1.0 - cos(PI * (touch + 1) / touches)) / 2.0  # slow, fast, slow
		_swipe.append(travel * (part - done))
		done = part


func _hold() -> Vector2:
	_hold_left -= 1
	if _hold_left % DECISION_TOUCHES == 0:
		var guess := _guess()
		is_narrow = _sees_narrow(guess)
		if is_narrow and _wants_hold:
			_hold_left = maxi(_hold_left, 2 * DECISION_TOUCHES)
		_hold_step = _get_missing(guess) / _get_mps_per_pixel() / 0.3 / TOUCHES_PER_S  # catches up in 0.3 s
		_hold_step = _hold_step.limit_length(FASTEST_FINGER_PX_PER_S / TOUCHES_PER_S)
	return _hold_step


func _choose_finger_place(travel: Vector2) -> Vector2:
	var place := Vector2(_dice.randfn(250.0, 38.0), _dice.randfn(338.0, 52.0)) - travel * 0.2
	return place.clamp(finger_area.position + Vector2(20, 20), finger_area.end - Vector2(20, 20))
