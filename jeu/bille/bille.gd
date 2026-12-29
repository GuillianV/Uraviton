# The ball of the 2023 prototype: each movement of the finger pushes it, relative to the camera.
extends RigidBody3D

## m/s given by one pixel of a 390 pixel wide screen. The prototype gave 0.06 per real pixel, about three times finer on a phone.
@export var push_per_pixel := 0.18


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		push(event.relative)


func push(drag: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var direction := Vector3(drag.x, 0.0, drag.y).rotated(Vector3.UP, camera.global_rotation.y)
	apply_central_impulse(direction * push_per_pixel)
