# The camera stays behind the way the player sends the ball. A bounce does not turn it; a wanted U-turn turns it gently.
extends Camera3D

const BACKWARD_DEG := 100.0  # further than this from where the camera looks, the ball comes back towards the player
const BEHIND_DEG := 30.0  # nearer than this to the way of the ball, the U-turn is done for the eye
const THROWN_MPS := 5.0  # only a wall changes the speed so much in one step: the finger gives 4.3 at most
const THROWN_DEG := 40.0  # just after that, a ball further than this from its aim goes where the wall sends it, not the finger
const REFERENCE_SCREEN := Vector2(390.0, 844.0)  # the screen on which camera_fov_deg is measured

@export var ball: RigidBody3D
@export var settings: DrivingSettings

## Where the camera looks, in radians around the vertical. The push of the finger always follows it.
var heading := 0.0

var _way := 0.0
var _turn_deg_per_s := 0.0
var _followed := Vector3.ZERO
var _is_u_turn := false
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
	_since_thrown_s = INF
	_rolled = _get_rolling()
	_followed = ball.global_position
	_place()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_since_thrown_s = 0.0 if _is_thrown() else _since_thrown_s + delta
	_rolled = _get_rolling()
	_choose_way()
	var late_deg := rad_to_deg(angle_difference(heading, _way))
	var big_deg := maxf(absf(late_deg) - settings.camera_big_turn_from_deg, 0.0)
	var wanted_deg_per_s := (absf(late_deg) - big_deg) * settings.camera_turn_per_s + big_deg * settings.camera_big_turn_per_s
	wanted_deg_per_s = minf(wanted_deg_per_s, settings.camera_max_turn_deg_per_s) * signf(late_deg)
	_turn_deg_per_s = move_toward(_turn_deg_per_s, wanted_deg_per_s, settings.camera_turn_acceleration_deg_per_s2 * delta)
	heading = wrapf(heading + deg_to_rad(_turn_deg_per_s) * delta, -PI, PI)
	_followed = _followed.lerp(ball.global_position, 1.0 - exp(-delta / settings.camera_follow_s))
	_place()


## By a wall, away from what the finger asks. A wall can also help to come back: the camera then follows at once.
func _is_thrown() -> bool:
	var rolling := _get_rolling()
	return rolling.distance_to(_rolled) > THROWN_MPS and rolling.angle_to(ball.aim) > _rolled.angle_to(ball.aim)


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
	var asked: Vector3 = ball.aim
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
