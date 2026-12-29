# Hits on real walls, as the game will make them: in front (4, 8 and 12 m/s), then on the side, then a graze. With the sounds and the buttons.
# The ball is thrown; this scene finds the hit itself, only to show it: the game does it in its own way.
extends Node3D

const THROWS := [  # from, speed, matter
	[Vector3(8, 0.5, 6.5), Vector3(0, 0, -5)],
	[Vector3(8, 0.5, 6.5), Vector3(0, 0, -8.5)],
	[Vector3(8, 0.5, 6.5), Vector3(0, 0, -12)],
	[Vector3(-17.5, 0.5, 10), Vector3(-9, 0, -7)],
	[Vector3(-19.0, 0.5, 14), Vector3(-0.7, 0, -7)],
]
const PERIOD_S := 1.0

var _last := Vector3.ZERO

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera


func _ready() -> void:
	_ball.contact_monitor = true
	_ball.max_contacts_reported = 8
	for throw in THROWS:
		_ball.go_to(throw[0])
		_camera.place_behind(0.0)
		_last = throw[1]
		_ball.linear_velocity = throw[1]
		await get_tree().create_timer(PERIOD_S).timeout


func _physics_process(_delta: float) -> void:
	var state := PhysicsServer3D.body_get_direct_state(_ball.get_rid())
	var speed := Vector3(_ball.linear_velocity.x, 0, _ball.linear_velocity.z)
	for i in state.get_contact_count():
		var normal := state.get_contact_local_normal(i)
		var lost := (speed - _last).dot(normal)
		if absf(normal.y) < 0.5 and lost > 0.2:
			print("CHOC %.2f s, %.1f m/s" % [Engine.get_physics_frames() / 120.0, lost], " en ", state.get_contact_collider_position(i))
			$Sons.hit(lost)
			$Choc.play(state.get_contact_collider_position(i), normal, lost)
			break
	_last = speed
	$Sons.roll(speed.length(), "herbe")
