# No closed hollow in the corners of the test ground: a ball dropped anywhere there comes back to the way with pushes, or falls.
# godot --headless --path jeu --fixed-fps 60 res://tests/coins.tscn
extends Node3D

const STEP_M := 0.3
const HEIGHT_M := 3.0
const LONGEST_S := 5.0
const WAY := Vector2(-14, -14)
const REACHED_M := 2.0
const PUSH_PX := 3.0  # for each step of the physics

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera
@onready var _start: Vector3 = _ball.global_position


func _ready() -> void:
	var stuck := 0
	var count := 0
	for corner_x: float in [-20.2, -10.2]:
		for i in 9:
			for j in 9:
				count += 1
				var place := Vector3(corner_x + i * STEP_M, HEIGHT_M, -20.2 + j * STEP_M)
				if not await _comes_back(place):
					stuck += 1
					printerr("ECHEC la bille lâchée en (%.1f, %.1f) reste en %s" % [place.x, place.z, _ball.global_position])
	print("MESURE billes lâchées dans les coins : %d, enfermées : %d" % [count, stuck])
	get_tree().quit(1 if stuck else 0)


func _comes_back(place: Vector3) -> bool:
	_ball.go_to(place)
	_camera.place_behind(0.0)
	for tick in 120:
		await get_tree().physics_frame
		if _has_fallen():
			return true
	for tick in int(LONGEST_S * Engine.physics_ticks_per_second):
		var gap := WAY - Vector2(_ball.global_position.x, _ball.global_position.z)
		if gap.length() < REACHED_M or _has_fallen():
			return true
		_ball.push(gap.normalized().rotated(_camera.heading) * PUSH_PX)
		await get_tree().physics_frame
	return false


func _has_fallen() -> bool:
	return _ball.global_position.distance_to(_start) < 1.0
