# The settings of driving and of the camera. Their values are in bille/conduite.tres, nowhere else.
class_name DrivingSettings
extends Resource

@export_group("Bille")
## Speed given by one pixel of finger travel, in pixels of the phone: the same on all widths and densities of screen.
@export var push_mps_per_pixel: float
## The most push that can wait in the ball: what a stronger gesture gives above it is lost. The strongest acceleration is this over push_spread_s.
@export var max_push_mps: float
## Part of a push that the ball receives at once, so that it moves as soon as the finger does.
@export var push_direct_part: float
## Time the ball takes to receive most of the rest. More: it feels heavier. 0: at once.
@export var push_spread_s: float
## Part of a sideways push that turns a fast ball. 1: all of it. Less: it turns wide.
@export var turn_strength: float
## Under this speed, turn_strength counts less and less, and not at all for a still ball.
@export var turn_full_from_mps: float
## The finger cannot push the ball faster than this.
@export var max_speed_mps: float
## Part of the speed lost each second: it sets how far the ball rolls.
@export var drag_per_s: float
## Speed lost each second whatever the speed: it makes the ball really stop.
@export var rolling_brake_mps2: float
## 1 is the gravity of the Earth.
@export var gravity_factor: float
## Part of the speed that a wall gives back to a fast ball. The floors do not follow it.
@export var wall_bounce: float
## From this speed against the wall, the ball gets all of wall_bounce.
@export var wall_bounce_full_from_mps: float
## Part of wall_bounce that a very slow ball gets.
@export var wall_bounce_slow_part: float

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
## Further than this from the way of the ball, the camera hurries.
@export var camera_big_turn_from_deg: float
## Turning speed for each degree above that.
@export var camera_big_turn_per_s: float
@export var camera_max_turn_deg_per_s: float
@export var camera_turn_acceleration_deg_per_s2: float
## A slower ball does not turn the camera.
@export var camera_turn_from_mps: float
## A ball that comes back towards the player turns the camera from this speed, even while the finger pulls. Slower: the camera stays.
@export var camera_back_from_mps: float
## A bounce that throws the ball further than this from the way the finger sent it does not turn the camera.
@export var camera_ignored_bounce_deg: float
## How much one pixel of finger travel, in pixels of the phone, counts in the way the player wants. Apart from the push, so that a heavier ball keeps the same camera.
@export var camera_aim_mps_per_pixel: float
## With a slow ball, the camera waits this long after the finger pulled towards the player.
## After a turn, the finger must rest this long before a gesture in the same way counts in the new view.
@export var camera_wait_after_pull_s: float
## After a hard bounce, the camera follows the ball for this long only if it goes nearly where the finger asks.
@export var camera_wait_after_hit_s: float

@export_group("Chute")
## Depth under the start at which the ball comes back.
@export var fall_depth_m: float
## The finger does nothing just after the return: its gesture was meant for the fall.
@export var deaf_after_fall_s: float
