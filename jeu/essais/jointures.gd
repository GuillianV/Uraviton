# Rolls the ball straight over the joints of the flat floors, and prints how high it jumps. A flat floor should give 0.
# godot --headless --path jeu --fixed-fps 60 res://essais/jointures.tscn        (ccd=0 : without the continuous detection)
extends Node3D

const TICKS_PER_S := 120
## Name, middle x, half width tried, z of the joint.
const JOINTS := [["plaine-virages", -11.0, 2.0, 0.0], ["plaine-planche", 13.0, 0.4, 0.0], ["planche-retour", 13.0, 0.4, -12.0], ["temoin sans jointure", -5.0, 4.0, 10.0]]
const SPEEDS_MPS := [3.0, 5.0, 7.0, 9.0, 11.5]
const TRIES := 12

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera

var _slowest_part := 1.0


func _ready() -> void:
	if "ccd=0" in OS.get_cmdline_user_args():
		_ball.continuous_cd = false
	print("ccd ", _ball.continuous_cd)
	# The whole push at once, so that the ball crosses the joint at the speed asked for.
	if "push_spread_s" in _ball.settings:
		_ball.settings.push_spread_s = 0.0
	for joint: Array in JOINTS:
		for speed: float in SPEEDS_MPS:
			var heights: Array[float] = []
			for index in TRIES:
				var x: float = joint[1] + joint[2] * (2.0 * index / (TRIES - 1) - 1.0)
				heights.append(await _cross(x, joint[3], speed, 1.0 if index % 2 else -1.0))
			var jumps := heights.filter(func(height: float) -> bool: return height > 0.02)
			print("%s, %.1f m/s : %d sauts sur %d, le plus haut %.2f m" % [joint[0], speed, jumps.size(), TRIES, heights.max()])
	print("vitesse obtenue : au moins %d %% de la vitesse demandée" % roundi(100.0 * _slowest_part))
	get_tree().quit(0)


func _cross(x: float, z: float, speed: float, way: float) -> float:
	_ball.go_to(Vector3(x, 0.5, z - way * 2.0))
	_camera.place_behind(PI if way > 0.0 else 0.0)
	for tick in 30:
		await get_tree().physics_frame
	_ball.push(Vector2(0, -speed / _ball.settings.push_mps_per_pixel))
	for tick in 3:
		await get_tree().physics_frame
	_slowest_part = minf(_slowest_part, absf(_ball.linear_velocity.z) / speed)
	var top := 0.0
	for tick in int(TICKS_PER_S * 4.0 / speed) + 20:
		await get_tree().physics_frame
		top = maxf(top, _ball.global_position.y - 0.5)
	return top
