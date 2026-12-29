# The rules of a game: a ball that falls comes back to the start. Tells the journal.
extends Node3D

const LEVEL := 0  # the test ground

@onready var _ball: RigidBody3D = $Bille
@onready var _camera: Camera3D = $Camera
@onready var player_settings := PlayerSettings.new(_ball.settings)
@onready var _start: Vector3 = _ball.global_position


func _ready() -> void:
	Journal.note("debut", {"niveau": LEVEL})


func _physics_process(_delta: float) -> void:
	var place := _ball.global_position
	if place.y < _start.y - _ball.settings.fall_depth_m:
		Journal.note("chute", {"niveau": LEVEL, "x": snappedf(place.x, 0.1), "y": snappedf(place.y, 0.1), "z": snappedf(place.z, 0.1)})
		_ball.go_to(_start)
		_camera.place_behind(0.0)
