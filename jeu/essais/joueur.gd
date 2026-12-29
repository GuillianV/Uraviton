# The simulated thumb. It follows a list of points, sees late, aims badly, flicks, and keeps the finger down where the path is narrow.
# Where each value comes from: docs/testeur/robot.md
extends RefCounted

const TOUCHES_PER_S := 60.0
const LONGEST_SWIPE_PX := 370.0
const FINGER_AREA := Rect2(20, 60, 350, 580)
const FASTEST_FINGER_PX_PER_S := 2500.0
const SMALLEST_FIX_PX := 25.0  # near the void, small swipes are worth it
const DECISION_TOUCHES := 6  # finger down, it changes its mind every 0.1 s
const NARROW_M := 3.6  # void to void
const SIDE_STEP_M := 0.5
const PANIC_AFTER_S := 3.0
const ALIGNED_DEG := 30.0
const ENTRY_PART := 0.6  # of the narrow speed, until the ball is aligned with the narrow path
const VOID_AHEAD_S := 0.5

const PROFILES := {
	"debutant": {"reaction_s": 0.35, "foresight": 0.5, "aim_deg": 18.0, "length_error": 0.35, "mistakes": 0.05, "shortest_px": 100.0,
		"flick_mps": 11.5, "flick_spread_mps": 2.5, "narrow_mps": 9.5, "swipe_s": 0.18, "pause_s": 0.3, "hold_part": 0.4, "long_part": 0.05},
	"habitue": {"reaction_s": 0.25, "foresight": 0.8, "aim_deg": 10.0, "length_error": 0.25, "mistakes": 0.02, "shortest_px": 100.0,
		"flick_mps": 11.5, "flick_spread_mps": 2.0, "narrow_mps": 9.5, "swipe_s": 0.2, "pause_s": 0.21, "hold_part": 0.75, "long_part": 0.14},
	"bon": {"reaction_s": 0.2, "foresight": 1.0, "aim_deg": 6.0, "length_error": 0.12, "mistakes": 0.005, "shortest_px": 80.0,
		"flick_mps": 12.5, "flick_spread_mps": 1.0, "narrow_mps": 10.0, "swipe_s": 0.16, "pause_s": 0.18, "hold_part": 0.9, "long_part": 0.14},
}

var profile: Dictionary
var is_down := false
var finger := Vector2.ZERO
var is_panicking := false
var is_narrow := false

var _dice: RandomNumberGenerator
var _ball: RigidBody3D
var _path: Array[Vector3] = []
var _leg := 0  # going from _path[_leg] to _path[_leg + 1]
var _along := 0.0
var _touch := 0
var _seen: Array[Dictionary] = []
var _swipe: Array[Vector2] = []
var _rest := 0
var _hold_left := 0
var _hold_step := Vector2.ZERO
var _is_holding := false
var _was_narrow := false
var _wants_hold := false
var _best := 0.0
var _best_touch := 0
var _panic_from := Vector3.ZERO


func setup(name: String, dice: RandomNumberGenerator, ball: RigidBody3D) -> void:
	profile = PROFILES[name].duplicate()
	_dice = dice
	_ball = ball
	_rest = roundi(profile.reaction_s * TOUCHES_PER_S)


func set_path(points: Array[Vector3]) -> void:
	_path = points
	_leg = 0
	_along = 0.0
	_reset_progress()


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


## After a fall: it takes the path again from the closest leg already seen.
func find_leg_again() -> void:
	var best := INF
	for leg in mini(_leg + 1, _path.size() - 1):
		var gap := Geometry3D.get_closest_point_to_segment(_ball.global_position, _path[leg], _path[leg + 1]).distance_to(_ball.global_position)
		if gap < best:
			best = gap
			_leg = leg
	_reset_progress()


## One touch of the screen, 60 per second: how far the finger slides, in pixels.
func play() -> Vector2:
	_touch += 1
	_seen.append({"place": _ball.global_position, "speed": _flat(_ball.linear_velocity), "heading": _ball.camera.heading, "push": Vector2.ZERO})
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
	if ended or (_is_holding and not FINGER_AREA.has_point(finger)):
		_lift()
	_seen[-1].push = travel.rotated(-_ball.camera.heading) * _ball.settings.push_mps_per_pixel
	return travel


func _lift() -> void:
	is_down = false
	_is_holding = false
	_swipe.clear()
	_rest = maxi(7, roundi(profile.pause_s * TOUCHES_PER_S * exp(_dice.randfn(0.0, 0.4))) - 1)


# --- What it knows

func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## Where the ball should be now, from what was seen a moment ago and what the thumb did since.
func _guess() -> Dictionary:
	var seen := _seen[0]
	var late_s: float = (_seen.size() - 1) / TOUCHES_PER_S * profile.foresight
	var speed: Vector2 = seen.speed
	for moment in _seen:
		speed += moment.push * profile.foresight
	speed = speed.limit_length(_ball.settings.max_speed_mps) * exp(-_ball.settings.drag_per_s * late_s)
	return {"place": _flat(seen.place) + (seen.speed + speed) / 2.0 * late_s, "speed": speed, "heading": seen.heading, "y": seen.place.y}


func _follow() -> void:
	if _path.size() < 2:
		return
	var place := _flat(_seen[0].place)
	for _again in 2:
		var from := _flat(_path[_leg])
		var way := _flat(_path[_leg + 1]) - from
		_along = clampf((place - from).dot(way.normalized()), 0.0, way.length())
		var is_close := place.distance_to(from + way) < 1.5 or (_along >= way.length() - 0.8 and place.distance_to(from + way) < 3.0)
		if is_close and _leg < _path.size() - 2:
			_leg += 1
		else:
			break
	var score := _leg * 1000.0 + _along
	if score > _best + 0.7:
		_best = score
		_best_touch = _touch
		is_panicking = false
	elif not is_panicking and get_stuck_s() > PANIC_AFTER_S:
		is_panicking = true
		_panic_from = _seen[0].place
	if is_panicking and _seen[0].place.distance_to(_panic_from) > 3.0:
		_reset_progress()


func _reset_progress() -> void:
	_best = _leg * 1000.0 - 1.0
	_best_touch = _touch
	is_panicking = false


## The point of the path this far ahead of the ball.
func _get_ahead(distance: float) -> Vector2:
	var leg := _leg
	var along := _along + distance
	while true:
		var length := _flat(_path[leg]).distance_to(_flat(_path[leg + 1]))
		if along <= length or leg == _path.size() - 2:
			return _flat(_path[leg]).move_toward(_flat(_path[leg + 1]), along)
		along -= length
		leg += 1
	return Vector2.ZERO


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
	var far: float = (1.2 + 0.25 * guess.speed.length()) if is_narrow else (2.0 + 0.45 * guess.speed.length())
	for part: float in [1.0, 0.7, 0.45]:
		var target := _get_ahead(far * part)
		if _is_line_on_ground(guess.place, target, guess.y):
			return target
	return _get_ahead(far * 0.45)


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
		_start_swipe(Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(80.0, LONGEST_SWIPE_PX))
	elif _dice.randf() < profile.mistakes:
		_start_swipe(Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(40.0, 200.0))
	elif is_narrow and _wants_hold or _dice.randf() < profile.long_part:
		_is_holding = true
		is_down = true
		_hold_left = roundi(_dice.randf_range(0.4, 0.8) * TOUCHES_PER_S)
		_hold_step = Vector2.ZERO
		finger = _choose_finger_place(Vector2.ZERO)
	else:
		_start_swipe(_get_missing(guess) / _ball.settings.push_mps_per_pixel)


## The speed to add, as the finger should slide it, with the errors of the thumb.
func _get_missing(guess: Dictionary) -> Vector2:
	var wanted_mps: float = _dice.randfn(profile.flick_mps, profile.flick_spread_mps)
	if is_narrow:
		wanted_mps *= profile.narrow_mps / profile.flick_mps
	var way: Vector2 = (_choose_target(guess) - guess.place).normalized()
	if is_narrow and guess.speed.length() > 1.0 and absf(rad_to_deg(guess.speed.angle_to(way))) > ALIGNED_DEG:
		wanted_mps *= ENTRY_PART
	var missing: Vector2 = (way * maxf(wanted_mps, 2.0) - guess.speed).rotated(guess.heading)
	return missing.rotated(deg_to_rad(_dice.randfn(0.0, profile.aim_deg))) * maxf(0.2, _dice.randfn(1.0, profile.length_error))


func _start_swipe(travel: Vector2) -> void:
	travel = travel.limit_length(LONGEST_SWIPE_PX)
	if travel.length() < (SMALLEST_FIX_PX if is_narrow or _runs_to_void() else profile.shortest_px):
		_rest = 4
		return
	var touches := clampi(roundi(profile.swipe_s * TOUCHES_PER_S * exp(_dice.randfn(0.0, 0.35))), 6, 24)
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
		_hold_step = _get_missing(guess) / _ball.settings.push_mps_per_pixel / 0.3 / TOUCHES_PER_S  # catches up in 0.3 s
		_hold_step = _hold_step.limit_length(FASTEST_FINGER_PX_PER_S / TOUCHES_PER_S)
	return _hold_step


func _choose_finger_place(travel: Vector2) -> Vector2:
	var place := Vector2(_dice.randfn(250.0, 38.0), _dice.randfn(338.0, 52.0)) - travel * 0.2
	return place.clamp(FINGER_AREA.position + Vector2(20, 20), FINGER_AREA.end - Vector2(20, 20))
