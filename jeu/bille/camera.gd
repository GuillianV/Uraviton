# The camera stays behind the way the player sends the ball. A bounce does not turn it; a wanted U-turn turns it gently.
extends Camera3D

const BACKWARD_DEG := 100.0  # further than this from where the camera looks, the ball comes back towards the player
const BEHIND_DEG := 30.0  # nearer than this to the way of the ball, the U-turn is done for the eye
const PULL_CONE_DEG := 60.0
const SMALLEST_GESTURE_PX := 6.0
const REFERENCE_SCREEN := Vector2(390.0, 844.0)  # the screen on which camera_fov_deg is measured

@export var ball: RigidBody3D
@export var settings: DrivingSettings

## Where the camera looks, in radians around the vertical. The push of the finger follows it, see get_push_heading().
var heading := 0.0

var _way := 0.0
var _turn_deg_per_s := 0.0
var _followed := Vector3.ZERO
var _is_u_turn := false
var _pull_heading := 0.0  # where the camera looked when the U-turn began
var _behind_s := 0.0
var _goes_as_wanted := false  # fast enough, and where the finger sends it: neither stopped nor thrown back by a wall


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
	_followed = ball.global_position
	_place()
	reset_physics_interpolation()


## The gestures that made the ball come back keep their meaning while the camera turns behind it, and until the finger rests or goes another way.
## A wall also ends it: with the camera behind the ball, the same pull would hold the ball against the wall.
func get_push_heading() -> float:
	return _pull_heading if _is_u_turn and _is_still_pulling() else heading


func _physics_process(delta: float) -> void:
	_choose_way()
	_end_u_turn(delta)
	var limit := settings.camera_max_turn_deg_per_s
	var wanted_deg_per_s := clampf(rad_to_deg(angle_difference(heading, _way)) * settings.camera_turn_per_s, -limit, limit)
	_turn_deg_per_s = move_toward(_turn_deg_per_s, wanted_deg_per_s, settings.camera_turn_acceleration_deg_per_s2 * delta)
	heading = wrapf(heading + deg_to_rad(_turn_deg_per_s) * delta, -PI, PI)
	_followed = _followed.lerp(ball.global_position, 1.0 - exp(-delta / settings.camera_follow_s))
	_place()


## The camera aims at the last way the ball really went. It keeps it when the ball is slow, or thrown aside by a bounce.
func _choose_way() -> void:
	var rolling := Vector3(ball.linear_velocity.x, 0.0, ball.linear_velocity.z)
	var is_fast := rolling.length() > settings.camera_turn_from_mps
	var is_wanted: bool = ball.aim != Vector3.ZERO and rad_to_deg(rolling.angle_to(ball.aim)) < settings.camera_ignored_bounce_deg
	_goes_as_wanted = is_fast and is_wanted
	if not _goes_as_wanted:
		return
	var way := atan2(-rolling.x, -rolling.z)
	if not _is_u_turn and rad_to_deg(absf(angle_difference(heading, way))) > BACKWARD_DEG:
		if rolling.length() < settings.camera_back_from_mps:
			return
		_is_u_turn = true
		_pull_heading = heading
		_behind_s = 0.0
	if _is_u_turn or ball.since_pull_s > settings.camera_wait_after_pull_s:
		_way = way


func _end_u_turn(delta: float) -> void:
	_behind_s = _behind_s + delta if rad_to_deg(absf(angle_difference(heading, _way))) < BEHIND_DEG else 0.0
	var is_stopped := _behind_s > 0.0 and not _goes_as_wanted
	if not _is_still_pulling() or is_stopped or minf(_behind_s, ball.since_finger_s) > settings.camera_wait_after_pull_s:
		_is_u_turn = false


func _is_still_pulling() -> bool:
	return ball.finger_way.length() < SMALLEST_GESTURE_PX or rad_to_deg(absf(ball.finger_way.angle_to(Vector2.DOWN))) < PULL_CONE_DEG


func _place() -> void:
	var back := Vector3(0.0, settings.camera_height_m, settings.camera_distance_m).rotated(Vector3.UP, heading)
	global_position = _followed + back
	global_rotation = Vector3(deg_to_rad(-settings.camera_pitch_deg), heading, 0.0)
