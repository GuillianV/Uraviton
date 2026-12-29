# Drives through every part of the test ground with small pushes, as a finger would: nothing blocks the ball or makes it fall.
extends Node3D

const REACHED_M := 1.2
const LONGEST_LEG_S := 8.0
const LARGEST_TRAVEL_PX := 8.0  # for one step of the physics at 60 per second
## Speed in m/s, then the places (x, z) in their order.
const LEGS := [
	[7.0, Vector2(11.5, 10)], [5.0, Vector2(12, 7)], [4.0, Vector2(13, 1)], [4.0, Vector2(13, -11)], [4.0, Vector2(10, -16)],
	[4.0, Vector2(13, -13)], [4.0, Vector2(13, 1)], [7.0, Vector2(0, 7)], [7.0, Vector2(0, -8)], [5.0, Vector2(0, -15)],
	[5.0, Vector2(9, -16)], [4.0, Vector2(13, -13)], [4.0, Vector2(13, 1)], [7.0, Vector2(-11, 3)], [7.0, Vector2(-11, -13)],
	[5.0, Vector2(-14, -16)], [7.0, Vector2(-17, -13)], [7.0, Vector2(-17, 5)],
]

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera


func _ready() -> void:
	var total_s := 0.0
	for leg: Array in LEGS:
		var leg_s := 0.0
		while _get_gap(leg[1]).length() > REACHED_M:
			_steer(_get_gap(leg[1]).normalized() * leg[0])
			await get_tree().physics_frame
			leg_s += get_physics_process_delta_time()
			if leg_s > LONGEST_LEG_S:
				printerr("ECHEC la bille n'arrive pas à ", leg[1], ", elle est à ", _ball.global_position)
				get_tree().quit(1)
				return
		total_s += leg_s
		print("%.1f s : %s" % [total_s, leg[1]])
	get_tree().quit(0)


func _get_gap(place: Vector2) -> Vector2:
	return place - Vector2(_ball.global_position.x, _ball.global_position.z)


func _steer(wanted_mps: Vector2) -> void:
	var missing := wanted_mps - Vector2(_ball.linear_velocity.x, _ball.linear_velocity.z)
	var travel: Vector2 = missing.rotated(_camera.heading) / _ball.settings.push_mps_per_pixel
	_ball.push(travel.limit_length(LARGEST_TRAVEL_PX * 60.0 / Engine.physics_ticks_per_second))
