# The camera of the 2023 prototype: it goes behind the direction in which the ball rolls.
extends Camera3D

const SLOWEST_SPEED := 0.1

@export var ball: RigidBody3D
@export var distance := 7.0
@export var height := 3.5
@export var follow_speed := 3.5


func _physics_process(delta: float) -> void:
	var velocity := Vector3(ball.linear_velocity.x, 0.0, ball.linear_velocity.z)
	if velocity.length() > SLOWEST_SPEED:
		var destination := ball.global_position - velocity.normalized() * distance + Vector3.UP * height
		global_position = global_position.lerp(destination, follow_speed * delta)
	if global_position.distance_to(ball.global_position) > SLOWEST_SPEED:
		look_at(ball.global_position)
