# The camera stays behind the way the player sends the ball. A bounce does not turn it; a wanted U-turn turns it gently.
extends Camera3D

const REFERENCE_SCREEN := Vector2(390.0, 844.0)  # the screen on which camera_fov_deg is measured

@export var ball: RigidBody3D
@export var settings: DrivingSettings

## Where the camera looks, in radians around the vertical. The push of the finger follows it.
var heading := 0.0

var _way := 0.0
var _turn_deg_per_s := 0.0
var _followed := Vector3.ZERO


func _ready() -> void:
	# The width of the view is fixed: on a page less high, the ball and the path keep their size.
	keep_aspect = KEEP_WIDTH
	fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(settings.camera_fov_deg) / 2.0) * REFERENCE_SCREEN.aspect()))
	place_behind(0.0)


func place_behind(new_heading: float) -> void:
	heading = new_heading
	_way = new_heading
	_turn_deg_per_s = 0.0
	_followed = ball.global_position
	_place()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_choose_way()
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
	if is_fast and is_wanted and ball.since_pull_s > settings.camera_wait_after_pull_s:
		_way = atan2(-rolling.x, -rolling.z)


func _place() -> void:
	var back := Vector3(0.0, settings.camera_height_m, settings.camera_distance_m).rotated(Vector3.UP, heading)
	global_position = _followed + back
	global_rotation = Vector3(deg_to_rad(-settings.camera_pitch_deg), heading, 0.0)
