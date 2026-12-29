# The rules of a game: a ball that falls comes back to the start, and so does the player who starts again. Tells the journal.
# Joins the ball to its sounds, to the picture of its hits, and to the panel of settings.
extends Node3D

const LEVEL := 0  # the test ground

@onready var _ball: RigidBody3D = $Bille
@onready var _camera: Camera3D = $Camera
@onready var player_settings := PlayerSettings.new(_ball.settings)
@onready var _start: Vector3 = _ball.global_position


func _ready() -> void:
	_ball.wall_hit.connect(func(place: Vector3, normal: Vector3, lost_mps: float) -> void:
		$Sons.hit(lost_mps)
		$Choc.play(place, normal, lost_mps))
	$EcranJeu.restart_pressed.connect(_restart)
	_join_panel()
	Journal.note("debut", {"niveau": LEVEL})


func _physics_process(_delta: float) -> void:
	var matter: String = _ball.get_floor_material()
	$Sons.roll(_ball.linear_velocity.length() if matter else 0.0, matter)
	var place := _ball.global_position
	if place.y < _start.y - _ball.settings.fall_depth_m:
		Journal.note("chute", {"niveau": LEVEL, "x": snappedf(place.x, 0.1), "y": snappedf(place.y, 0.1), "z": snappedf(place.z, 0.1)})
		_go_to_start()


func _restart() -> void:
	Journal.note("abandon", {"niveau": LEVEL})
	_go_to_start()


func _go_to_start() -> void:
	_ball.go_to(_start)
	_camera.place_behind(0.0)


func _join_panel() -> void:
	$Panneau.show_settings(player_settings.get_rows())
	$Panneau.setting_changed.connect(player_settings.slide)
	$Panneau.reset_pressed.connect(func() -> void:
		player_settings.reset()
		$Panneau.show_settings(player_settings.get_rows()))
	$Panneau.send_pressed.connect(player_settings.send)
