# The rules of a game: a ball that falls comes back to the start, and so does the player who starts again. Tells the journal.
# Joins the ball to its sounds, to the picture of its hits, and to the panel of settings.
extends Node3D

const TEST_GROUND := 0

## Empty: the test ground. Otherwise a level takes its place, see docs/developpeur/niveaux.md.
@export_file("*.json") var level_path := ""

var level: Level

@onready var _ball: RigidBody3D = $Bille
@onready var _camera: Camera3D = $Camera
@onready var player_settings := PlayerSettings.new(_ball.settings)
@onready var _start: Vector3 = _ball.global_position
@onready var _back_place := _start  # where a fall brings the ball back
var _back_heading := 0.0


func _ready() -> void:
	if level_path:
		_open_level()
	_ball.wall_hit.connect(func(place: Vector3, normal: Vector3, lost_mps: float) -> void:
		$Sons.hit(lost_mps)
		$Choc.play(place, normal, lost_mps))
	$EcranJeu.restart_pressed.connect(_restart)
	_join_panel()
	Journal.note("debut", {"niveau": _get_number()})


func _physics_process(_delta: float) -> void:
	var matter: String = _ball.get_floor_material()
	$Sons.roll(_ball.linear_velocity.length() if matter else 0.0, matter)
	var place := _ball.global_position
	if level:
		var relay := level.find_relay(place)
		if relay:
			_back_place = relay.place
			_back_heading = relay.heading
	if _is_fallen(place):
		Journal.note("chute", {"niveau": _get_number(), "x": snappedf(place.x, 0.1), "y": snappedf(place.y, 0.1), "z": snappedf(place.z, 0.1)})
		_go_back()


func _restart() -> void:
	Journal.note("abandon", {"niveau": _get_number()})
	_go_to_start()


func _go_to_start() -> void:
	_back_place = _start
	_back_heading = level.start.heading if level else 0.0
	_go_back()


func _go_back() -> void:
	_ball.go_to(_back_place)
	_camera.place_behind(_back_heading)


func _is_fallen(place: Vector3) -> bool:
	return level.is_fallen(place) if level else place.y < _start.y - _ball.settings.fall_depth_m


func _get_number() -> int:
	return level.number if level else TEST_GROUND


func _open_level() -> void:
	var opened := Level.open(level_path)
	if opened.problems:
		opened.free()
		return
	level = opened
	$Terrain.free()
	level.name = "Terrain"
	add_child(level)
	_start = level.start.place
	_go_to_start()


func _join_panel() -> void:
	$Panneau.show_settings(player_settings.get_rows())
	$Panneau.setting_changed.connect(player_settings.slide)
	$Panneau.reset_pressed.connect(func() -> void:
		player_settings.reset()
		$Panneau.show_settings(player_settings.get_rows()))
	$Panneau.send_pressed.connect(player_settings.send)
