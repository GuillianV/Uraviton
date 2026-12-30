# The rules of a game: the clock starts at the first push and stops when the ball touches the mast. A ball that falls comes back to the last relay. Tells the journal.
# Joins the ball to its sounds and to the picture of its hits. The driving is that of bille/conduite.tres, the same for everybody.
extends Node3D

const TEST_GROUND := 0
const FIRST_LEVEL := "res://niveaux/tutoriel.json"
const FINISH := preload("res://art/arrivee.tscn")
const PANEL := preload("res://interface/panneau.tscn")

## A level that takes the place of the test ground, see docs/developpeur/niveaux.md.
## Empty: the first level when the game is launched, the test ground when a test or the robot holds this scene.
@export_file("*.json") var level_path := ""
## For our trials only: the panel of settings, and the values it kept. Never in the published game.
@export var has_panel := false

## Where the times and the feats of this game are kept. Null: nothing is kept, as in the tests and with the robot. The home island gives it before adding this scene.
var memory: GameMemory

## Give one that is already built before adding this scene, or let level_path open it.
var level: Level
## The one that built it: takes it back to the home island.
var loader: GameLoader
var player_settings: PlayerSettings  # only with the panel

@onready var _ball: RigidBody3D = $Bille
@onready var _camera: Camera3D = $Camera
@onready var _start: Vector3 = _ball.global_position
@onready var _back_place := _start  # where a fall brings the ball back
var _back_heading := 0.0
var _finish: Node3D
var _time_s := 0.0
var _is_running := false
var _is_finished := false
var _feats: FeatWatcher  # only with a memory
var _ball_id := ""  # the one that rolls, only with a memory


func _ready() -> void:
	SceneSwap.put_journal_last(self)
	if not level and not level_path and get_tree().current_scene == self and FileAccess.file_exists(FIRST_LEVEL):
		level_path = FIRST_LEVEL
	if not level and level_path:
		level = _open_level()
	if level:
		_place_level()
	if memory:
		_ball_id = memory.ball_id
		$Bille/Dessin.set_surface_override_material(0, Balls.get_look(_ball_id))
	_ball.wall_hit.connect(func(place: Vector3, normal: Vector3, lost_mps: float) -> void:
		$Sons.hit(lost_mps)
		$Choc.play(place, normal, lost_mps))
	$EcranJeu.restart_pressed.connect(func() -> void:
		Journal.note("abandon", {"niveau": _get_number()})
		_begin())
	$Resultat.restart_pressed.connect(_begin)
	$Resultat.back_pressed.connect(func() -> void: _open_home.call_deferred())  # after the answer of the sheet to this tap
	if has_panel:
		_add_panel()
	_begin()


## Behind the loading screen: what this scene shows later is drawn once.
func prepare() -> void:
	await $Resultat.prepare()


func _process(_delta: float) -> void:
	if GameScreen.is_pace_watched:
		GameScreen.watch_pace(_is_running and not _is_finished, Time.get_ticks_usec() / 1e6)


func _physics_process(delta: float) -> void:
	var matter: String = _ball.get_floor_material()
	$Sons.roll(_ball.linear_velocity.length() if matter else 0.0, matter)
	var place := _ball.global_position
	if _is_finished:
		_ball.linear_velocity = level.hold(place, _ball.linear_velocity, delta)
		return
	_run_clock(delta)
	if _feats:
		_feats.look(place, delta)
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
		if _feats:
			_feats.fall()
		_go_back()


## A new game, from the start.
func _begin() -> void:
	_time_s = 0.0
	_is_running = false
	_is_finished = false
	$EcranJeu.show_time(0.0)
	$EcranJeu.show()
	if has_panel:
		$Panneau.show()
	$Resultat.close()
	if _finish:
		_finish.raise_flag()
	_back_place = _start
	_back_heading = level.start.heading if level else 0.0
	if _feats:
		_feats.begin()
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
	var record_s := 0.0  # before this game
	var new_feats: Array[String] = []
	if memory:
		var times := memory.best_times(_get_number())
		if times:
			record_s = times[0].time_s
		memory.add_time(_get_number(), _time_s, _ball_id)
		new_feats = _feats.finish(_time_s, memory.feats)
		for feat in new_feats:
			memory.add_feat(feat, _get_number())
		AccountPage.tell_progress(memory)
	_finish.celebrate()
	$EcranJeu.hide()
	if has_panel:
		$Panneau.hide()
	$Resultat.show_result(_time_s, record_s, Feats.sort_by_rarity(new_feats))


## The home island takes the place of this game, behind the loading screen.
func _open_home() -> void:
	if not loader:
		loader = GameLoader.new(level_path)
	LoadingPassage.cross(self, Texts.read("loading"), memory.ball_id if memory else "rouge", loader, func() -> Node:
		if level:
			remove_child(level)
		return loader.take_home(memory, level))


func _go_back() -> void:
	_ball.go_to(_back_place)
	_camera.place_behind(_back_heading)


func _is_fallen(place: Vector3) -> bool:
	return level.is_fallen(place) if level else place.y < _start.y - _ball.settings.fall_depth_m


func _get_number() -> int:
	return level.number if level else TEST_GROUND


## Null when the level has problems.
func _open_level() -> Level:
	var opened := Level.open(level_path)
	if opened.problems:
		opened.free()
		return null
	return opened


func _place_level() -> void:
	$Terrain.free()
	level.name = "Terrain"
	add_child(level)
	_start = level.start.place
	_finish = FINISH.instantiate()
	_finish.position = level.finish.place + Vector3.DOWN * Level.BALL_RADIUS_M
	_finish.rotation.y = level.finish.heading
	add_child(_finish)
	if memory:
		_feats = FeatWatcher.new(level, _ball.get_rid())


func _add_panel() -> void:
	player_settings = PlayerSettings.new(_ball.settings)
	add_child(PANEL.instantiate())
	$Panneau.show_settings(player_settings.get_rows())
	$Panneau.setting_changed.connect(player_settings.slide)
	$Panneau.reset_pressed.connect(func() -> void:
		player_settings.reset()
		$Panneau.show_settings(player_settings.get_rows()))
	$Panneau.send_pressed.connect(player_settings.send)
