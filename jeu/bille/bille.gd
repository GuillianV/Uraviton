# The ball: each movement of the finger pushes it, relative to the camera. A still finger does nothing.
extends RigidBody3D

const RADIUS_M := 0.5
const SMALLEST_AIM_MPS := 0.01

@export var settings: DrivingSettings
@export var camera: Camera3D

## The speed that the finger asked for, on the ground plane. A bounce turns the ball, never the aim.
var aim := Vector3.ZERO
var since_pull_s := INF

var _waiting_travel := Vector2.ZERO
var _deaf_s := 0.0


func _ready() -> void:
	gravity_scale = settings.gravity_factor


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		push(event.relative)


## The only door to move the ball, for the finger and for the robot. travel is in pixels of a screen 390 wide.
func push(travel: Vector2) -> void:
	if _deaf_s <= 0.0:
		_waiting_travel += travel


func go_to(place: Vector3) -> void:
	global_transform = Transform3D(Basis.IDENTITY, place)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	aim = Vector3.ZERO
	since_pull_s = INF
	_waiting_travel = Vector2.ZERO
	_deaf_s = settings.deaf_after_fall_s
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_deaf_s -= delta
	since_pull_s = 0.0 if _waiting_travel.y > absf(_waiting_travel.x) else since_pull_s + delta
	var travel := Vector3(_waiting_travel.x, 0.0, _waiting_travel.y)
	var gain := travel.rotated(Vector3.UP, camera.heading) * settings.push_mps_per_pixel
	_waiting_travel = Vector2.ZERO

	var before := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	var limit := maxf(settings.max_speed_mps, before.length())
	var pushed := (before + gain).limit_length(limit)
	var rolling := (pushed * exp(-settings.drag_per_s * delta)).move_toward(Vector3.ZERO, settings.rolling_brake_mps2 * delta)
	linear_velocity = Vector3(rolling.x, linear_velocity.y, rolling.z)
	angular_velocity = Vector3.UP.cross(rolling) / RADIUS_M
	aim = (aim + gain).limit_length(maxf(rolling.length(), SMALLEST_AIM_MPS))
