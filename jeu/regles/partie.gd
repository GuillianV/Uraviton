# The rules of a game: the clock starts at the first push and stops at the finish. A ball that falls comes back to the last relay. Tells the journal.
# Joins the ball to its sounds, to the picture of its hits, and to the panel of settings.
extends Node3D

const TEST_GROUND := 0
const FIRST_LEVEL := "res://niveaux/tutoriel.json"
const FINISH := preload("res://art/arrivee.tscn")

## A level that takes the place of the test ground, see docs/developpeur/niveaux.md.
## Empty: the first level when the game is launched, the test ground when a test or the robot holds this scene.
@export_file("*.json") var level_path := ""

var level: Level

@onready var _ball: RigidBody3D = $Bille
@onready var _camera: Camera3D = $Camera
@onready var player_settings := PlayerSettings.new(_ball.settings)
@onready var _start: Vector3 = _ball.global_position
@onready var _back_place := _start  # where a fall brings the ball back
var _back_heading := 0.0
var _finish: Node3D
var _time_s := 0.0
var _is_running := false
var _is_finished := false


func _ready() -> void:
	if not level_path and get_tree().current_scene == self and FileAccess.file_exists(FIRST_LEVEL):
		level_path = FIRST_LEVEL
	if level_path:
		_open_level()
	_ball.wall_hit.connect(func(place: Vector3, normal: Vector3, lost_mps: float) -> void:
		$Sons.hit(lost_mps)
		$Choc.play(place, normal, lost_mps))
	$EcranJeu.restart_pressed.connect(func() -> void:
		Journal.note("abandon", {"niveau": _get_number()})
		_begin())
	$Resultat.restart_pressed.connect(_begin)
	_join_panel()
	_begin()


func _physics_process(delta: float) -> void:
	var matter: String = _ball.get_floor_material()
	$Sons.roll(_ball.linear_velocity.length() if matter else 0.0, matter)
	var place := _ball.global_position
	if _is_finished:
		_ball.linear_velocity = level.hold(place, _ball.linear_velocity, delta)
		return
	_run_clock(delta)
	if level:
		if level.is_finished(place):
			_end()
			return
		var relay := level.find_relay(place)
		if relay:
			_back_place = relay.place
			_back_heading = relay.heading
	if _is_fallen(place):
		Journal.note("chute", {"niveau": _get_number(), "x": snappedf(place.x, 0.1), "y": snappedf(place.y, 0.1), "z": snappedf(place.z, 0.1)})
		_go_back()


## A new game, from the start.
func _begin() -> void:
	_time_s = 0.0
	_is_running = false
	_is_finished = false
	$EcranJeu.show_time(0.0)
	_show_result(false)
	_back_place = _start
	_back_heading = level.start.heading if level else 0.0
	_go_back()
	Journal.note("debut", {"niveau": _get_number()})


func _run_clock(delta: float) -> void:
	if _is_running:
		_time_s += delta
		$EcranJeu.show_time(_time_s)
	elif _ball.since_finger_s == 0.0:
		_is_running = true


func _end() -> void:
	_is_finished = true
	_ball.ignore_finger()
	Journal.note("reussite", {"niveau": _get_number(), "duree": snappedf(_time_s, 0.01)})
	_finish.celebrate()
	_show_result(true)


func _show_result(is_shown: bool) -> void:
	$EcranJeu.visible = not is_shown
	$Panneau.visible = not is_shown
	if is_shown:
		$Resultat.show_result(_time_s)
	else:
		$Resultat.close()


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
	_finish = FINISH.instantiate()
	_finish.passage_m = 2.0 * level.finish.half_m
	_finish.court_m = level.finish.court_m
	_finish.position = level.finish.place + Vector3.DOWN * Level.BALL_RADIUS_M
	_finish.rotation.y = level.finish.heading
	add_child(_finish)


func _join_panel() -> void:
	$Panneau.show_settings(player_settings.get_rows())
	$Panneau.setting_changed.connect(player_settings.slide)
	$Panneau.reset_pressed.connect(func() -> void:
		player_settings.reset()
		$Panneau.show_settings(player_settings.get_rows()))
	$Panneau.send_pressed.connect(player_settings.send)
