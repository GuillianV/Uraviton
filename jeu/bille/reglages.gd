# The settings of driving and of the camera. Their values are in bille/conduite.tres, nowhere else.
class_name DrivingSettings
extends Resource

@export_group("Bille")
## Speed given by one pixel of finger travel, on a screen 390 pixels wide.
@export var push_mps_per_pixel: float
## The finger cannot push the ball faster than this.
@export var max_speed_mps: float
## Part of the speed lost each second: it sets how far the ball rolls.
@export var drag_per_s: float
## Speed lost each second whatever the speed: it makes the ball really stop.
@export var rolling_brake_mps2: float
## 1 is the gravity of the Earth.
@export var gravity_factor: float

@export_group("Caméra")
@export var camera_distance_m: float
@export var camera_height_m: float
## How far the camera looks down. More: the ball goes up on the screen.
@export var camera_pitch_deg: float
## From the top to the bottom of a 390 x 844 screen. The width seen is the same on all phones.
@export var camera_fov_deg: float
## Time the camera takes to catch up with the ball.
@export var camera_follow_s: float
## Turning speed for each degree between the camera and the way the ball goes.
@export var camera_turn_per_s: float
@export var camera_max_turn_deg_per_s: float
@export var camera_turn_acceleration_deg_per_s2: float
## A slower ball does not turn the camera.
@export var camera_turn_from_mps: float
## A bounce that throws the ball further than this from the way the finger sent it does not turn the camera.
@export var camera_ignored_bounce_deg: float
## The camera waits this long after the finger pulled towards the player.
@export var camera_wait_after_pull_s: float

@export_group("Chute")
## Depth under the start at which the ball comes back.
@export var fall_depth_m: float
## The finger does nothing just after the return: its gesture was meant for the fall.
@export var deaf_after_fall_s: float
