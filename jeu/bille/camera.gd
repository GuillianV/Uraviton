# The camera stays behind the way the player sends the ball. A bounce does not turn it; a wanted U-turn turns it gently.
extends Camera3D

const BACKWARD_DEG := 100.0  # further than this from where the camera looks, the ball comes back towards the player
const BEHIND_DEG := 30.0  # nearer than this to the way of the ball, the U-turn is done for the eye
const SAME_WAY_DEG := 35.0  # nearer than this to the first gesture of a series, the finger still asks for the same way
const SAME_PULL_DEG := 60.0  # the same towards the player, during a U-turn: the thumb is less steady there
const FORWARD_DEG := 45.0  # a gesture nearer than this to the top of the screen pushes where the camera looks
const SMALLEST_GESTURE_PX := 20.0  # the first pixels of a gesture do not tell its way yet
const LEANING_DEG := 25.0  # a pull further than this from the bottom of the screen also asks to turn: when the user complained, the pulls were under 21 or over 34
const LEANING_PX := 60.0  # the thumb draws a curve: a leaning pull often begins straight
const TURNED_DEG := 10.0  # nearer than this to the way of the ball, the U-turn is over for the finger too: further, the next pull would bend the way back
const UNCLEAR_DEG := 15.0  # the series and the view further apart than this: the ball waits to know which one a new gesture follows
const THROWN_MPS := 5.0  # only a wall changes the speed so much in one step: the finger gives 4.3 at most
const THROWN_DEG := 40.0  # just after that, a ball further than this from its aim goes where the wall sends it, not the finger
const REFERENCE_SCREEN := Vector2(390.0, 844.0)  # the screen on which camera_fov_deg is measured

@export var ball: RigidBody3D
@export var settings: DrivingSettings

## Where the camera looks, in radians around the vertical. The push of the finger follows it, see get_push_heading().
var heading := 0.0

var _way := 0.0
var _turn_deg_per_s := 0.0
var _followed := Vector3.ZERO
var _is_u_turn := false
var _is_gesture := false  # the finger slides, and the ball already took its first pixels
var _gesture_heading := 0.0  # of its push, from its first pixel to its last
var _gesture_way := Vector2.ZERO  # on the screen, zero until it is known
var _finger_way := Vector2.ZERO  # at the last step: at the end of a gesture, its whole way
var _is_series := false  # gestures that ask for the same way, without a long rest
var _series_way := Vector2.ZERO  # of its first gesture, on the screen
var _series_heading := 0.0  # where the camera looked when its first gesture began; in a series that turns, where it looks now
var _is_series_turning := false  # sideways, or towards the player and to one side: the push follows the view
var _is_series_obeyed := false  # the ball went where the series asks
var _is_series_done := false  # it only waits for the end of the gesture
var _behind_s := 0.0
var _since_thrown_s := INF
var _rolled := Vector3.ZERO  # the speed at the last step


func _ready() -> void:
	keep_aspect = KEEP_WIDTH
	get_window().size_changed.connect(_fit_screen)
	_fit_screen()
	place_behind(0.0)


## The width of the view is the same on every upright phone: on a page less high, the ball and the path keep their size. A wide screen shows more on its sides.
func _fit_screen() -> void:
	var half_width := tan(deg_to_rad(settings.camera_fov_deg) / 2.0) * REFERENCE_SCREEN.aspect()
	fov = rad_to_deg(2.0 * atan(half_width * GameScreen.get_frame().x / REFERENCE_SCREEN.x))


func place_behind(new_heading: float) -> void:
	heading = new_heading
	_way = new_heading
	_turn_deg_per_s = 0.0
	_is_u_turn = false
	_is_gesture = false
	_is_series = false
	_since_thrown_s = INF
	_rolled = _get_rolling()
	_followed = ball.global_position
	_place()
	reset_physics_interpolation()


## A gesture keeps the meaning it had when the finger came down, whatever the camera or a wall does then. So do the next ones in the same way, see _follow_finger().
## Not to one side, backwards or not: there the push follows the view, and the ball turns as long as the finger slides to that side.
func get_push_heading() -> float:
	if _is_gesture:
		return heading if _is_turning_away() else _gesture_heading
	return _series_heading if _is_series and (ball.finger_way.length() < ball.CLEAR_WAY_PX or _is_near_way(_series_way)) else heading


func _physics_process(delta: float) -> void:
	_since_thrown_s = 0.0 if _is_thrown() else _since_thrown_s + delta
	_rolled = _get_rolling()
	_follow_gesture()
	_follow_finger(delta)
	_choose_way()
	var late_deg := rad_to_deg(angle_difference(heading, _way))
	var big_deg := maxf(absf(late_deg) - settings.camera_big_turn_from_deg, 0.0)
	var wanted_deg_per_s := (absf(late_deg) - big_deg) * settings.camera_turn_per_s + big_deg * settings.camera_big_turn_per_s
	wanted_deg_per_s = minf(wanted_deg_per_s, settings.camera_max_turn_deg_per_s) * signf(late_deg)
	_turn_deg_per_s = move_toward(_turn_deg_per_s, wanted_deg_per_s, settings.camera_turn_acceleration_deg_per_s2 * delta)
	heading = wrapf(heading + deg_to_rad(_turn_deg_per_s) * delta, -PI, PI)
	if _is_series and _is_series_turning:
		_series_heading = heading
		_gesture_heading = heading
	_followed = _followed.lerp(ball.global_position, 1.0 - exp(-delta / settings.camera_follow_s))
	_place()


## The heading of the push is chosen once, with the first pixels. It changes only when the finger itself turns, or with the view in a series sideways.
func _follow_gesture() -> void:
	if ball.finger_way == Vector2.ZERO:
		if _is_gesture and _is_series_turning and _is_straight_pull(_finger_way):
			_is_series = false
		_is_gesture = false
		return
	_finger_way = ball.finger_way
	if not _is_gesture and not ball.is_holding:
		_gesture_heading = get_push_heading()
		_gesture_way = Vector2.ZERO
		_is_gesture = true
	if _is_gesture and _is_turning_away():
		_gesture_heading = heading
		_gesture_way = Vector2.ZERO
		_is_series = false
	if _is_gesture and not _gesture_way and ball.finger_way.length() >= SMALLEST_GESTURE_PX:
		_gesture_way = ball.finger_way


## From the way of its first pixels or, just when it gets long enough to tell, from that of the series it seemed to follow.
func _is_turning_away() -> bool:
	if ball.finger_way.length() < SMALLEST_GESTURE_PX or not (_gesture_way or _is_series):
		return false
	return not _is_near_way(_gesture_way if _gesture_way else _series_way)


## A series towards the player keeps its meaning, and one to a side its side of the screen, until the finger rests with the camera behind the ball, or goes another way.
## The U-turn also ends the first one, between two gestures: the next pull is towards the player in the new view, brakes the ball and brings it back.
## A wall also ends it: with the camera behind the ball, the same pull would hold the ball against the wall.
## Forward, each gesture takes the view it finds: along a curve, the first one would send the ball into the wall.
func _follow_finger(delta: float) -> void:
	_behind_s = _behind_s + delta if rad_to_deg(absf(angle_difference(heading, _way))) < BEHIND_DEG else 0.0
	if _is_series:
		var is_obeyed := _is_near(_get_rolling(), _get_asked())
		var is_stopped := _is_series_obeyed and not is_obeyed and _behind_s > 0.0
		_is_series_obeyed = _is_series_obeyed or is_obeyed
		_is_series_turning = _is_series_turning or _is_leaning()
		var is_turned := rad_to_deg(absf(angle_difference(heading, _way))) < TURNED_DEG and rad_to_deg(absf(angle_difference(heading, _series_heading))) > BACKWARD_DEG
		_is_series_done = _is_series_done or is_stopped or is_turned
		var is_forward := rad_to_deg(absf(_series_way.angle_to(Vector2.UP))) < FORWARD_DEG
		var is_over: bool = ball.finger_way == Vector2.ZERO if is_forward else minf(_behind_s, ball.since_finger_s) > settings.camera_wait_after_pull_s
		_is_series = not is_over and not (_is_series_done and ball.finger_way == Vector2.ZERO)
	if not _is_series and _is_gesture and _gesture_way:
		_is_series = true
		_is_series_obeyed = false
		_is_series_done = false
		_series_way = ball.finger_way
		_series_heading = _gesture_heading
		_is_series_turning = _is_sideways(_series_way)
	ball.is_way_unclear = not _is_gesture and _is_series and rad_to_deg(absf(angle_difference(heading, _series_heading))) > UNCLEAR_DEG


func _is_sideways(way: Vector2) -> bool:
	var from_top_deg := rad_to_deg(absf(way.angle_to(Vector2.UP)))
	return from_top_deg >= FORWARD_DEG and from_top_deg <= 180.0 - FORWARD_DEG


## Only before the view turns: during a U-turn, the push would jump from the way of the series to that of the view.
func _is_leaning() -> bool:
	return ball.finger_way.length() >= LEANING_PX and ball.finger_way.y > 0.0 and not _is_straight_pull(ball.finger_way) \
			and rad_to_deg(absf(angle_difference(heading, _series_heading))) < UNCLEAR_DEG


func _is_straight_pull(way: Vector2) -> bool:
	return rad_to_deg(absf(way.angle_to(Vector2.DOWN))) <= LEANING_DEG


func _is_near_way(asked_way: Vector2) -> bool:
	var is_pull := _behind_s <= 0.0 and rad_to_deg(absf(asked_way.angle_to(Vector2.DOWN))) < FORWARD_DEG
	return rad_to_deg(absf(ball.finger_way.angle_to(asked_way))) < (SAME_PULL_DEG if is_pull else SAME_WAY_DEG)


## By a wall, away from what the finger asks. A wall can also help to come back: the camera then follows at once.
func _is_thrown() -> bool:
	var rolling := _get_rolling()
	return rolling.distance_to(_rolled) > THROWN_MPS and rolling.angle_to(ball.aim) > _rolled.angle_to(ball.aim)


## The way that the finger asks for, on the ground plane: that of the series, else what is left of the last gestures.
func _get_asked() -> Vector3:
	return Vector3(_series_way.x, 0.0, _series_way.y).rotated(Vector3.UP, _series_heading) if _is_series else ball.aim


## Fast enough, and where the finger sends it: neither stopped nor thrown back by a wall.
func _is_near(rolling: Vector3, asked: Vector3) -> bool:
	return asked != Vector3.ZERO and rolling.length() > settings.camera_turn_from_mps and rad_to_deg(rolling.angle_to(asked)) < settings.camera_ignored_bounce_deg


## The ball already turns from where the camera looks to where the finger sends it: no need to wait for the end of the bend.
func _is_between(way: float, asked: Vector3) -> bool:
	var asked_turn := angle_difference(heading, atan2(-asked.x, -asked.z))
	var turn := angle_difference(heading, way)
	return asked != Vector3.ZERO and turn * asked_turn > 0.0 and absf(turn) < absf(asked_turn)


func _get_rolling() -> Vector3:
	return Vector3(ball.linear_velocity.x, 0.0, ball.linear_velocity.z)


## The camera aims at the last way the ball really went. It keeps it when the ball is slow, or thrown aside by a bounce.
## A slow ball that the finger pulls back does not turn it either: the player only brakes, or comes back a little.
func _choose_way() -> void:
	var rolling := _get_rolling()
	var way := atan2(-rolling.x, -rolling.z)
	var asked := _get_asked()
	if rolling.length() < settings.camera_turn_from_mps or not (_is_near(rolling, asked) or _is_between(way, asked)):
		return
	if _since_thrown_s < settings.camera_wait_after_hit_s and rad_to_deg(rolling.angle_to(ball.aim)) > THROWN_DEG:
		return
	var late_deg := rad_to_deg(absf(angle_difference(heading, way)))
	var is_small_pull: bool = late_deg > BACKWARD_DEG or ball.since_pull_s <= settings.camera_wait_after_pull_s
	if is_small_pull and not _is_u_turn and rolling.length() < settings.camera_back_from_mps:
		return
	_way = way
	_is_u_turn = late_deg > (BEHIND_DEG if _is_u_turn else BACKWARD_DEG)


func _place() -> void:
	var back := Vector3(0.0, settings.camera_height_m, settings.camera_distance_m).rotated(Vector3.UP, heading)
	global_position = _followed + back
	global_rotation = Vector3(deg_to_rad(-settings.camera_pitch_deg), heading, 0.0)
