# What is written over the island: « Jouer », the wheel that opens the sound and nothing else, the names of the places, and how to skip the way to the level.
# It knows nothing about the island: it is told where each place is on the screen.
extends CanvasLayer

const SOUND_PATH := "user://son.cfg"  # the same as ecran_jeu.gd: one choice for the whole game

signal play_pressed
signal skip_pressed

const PLAY_SIDE_GAP := 24.0

var _is_muted := false

@onready var _play: TouchButton = $Jouer
@onready var _wheel: TouchButton = $Roue
@onready var _sound: TouchButton = $Son
@onready var _skip: TouchZone = $Passer
@onready var _names: PlaceNames = $Noms


func _ready() -> void:
	close()
	_skip.draw.connect(_draw_skip)
	get_window().size_changed.connect(_lay_out)
	_lay_out()
	_play.tapped.connect(func() -> void:
		close()  # a second tap starts nothing more
		play_pressed.emit())
	_skip.tapped.connect(func() -> void:
		close()
		skip_pressed.emit())
	_wheel.tapped.connect(func() -> void: _open_sound(not _sound.visible))
	_sound.tapped.connect(func() -> void: _mute(not _is_muted, true))


## The buttons of the island. level_name: the one that « Jouer » leads to.
func show_home(level_name: String) -> void:
	close()
	var memory := ConfigFile.new()
	memory.load(SOUND_PATH)  # no file the first time: the sound is on
	_mute(memory.get_value("son", "coupe", false))
	_play.side_text = level_name
	for part: Control in [_play, _wheel, _names]:
		part.show()


## While the ball rolls to its level: a tap anywhere tells skip_pressed.
func show_skip() -> void:
	close()
	_skip.show()


## Nothing left on the screen. The names come back with show_home.
func close() -> void:
	_open_sound(false)
	for part: Control in [_play, _wheel, _names, _skip]:
		part.hide()


## place: "ilot", "atelier" or "arbre". at: the point of the screen just above it; can be called at each frame. stage: GameMemory.stage.
func show_place(place: String, at: Vector2, stage: int) -> void:
	_names.show_place(place, at, stage)


## For good, once it was touched.
func hide_place(place: String) -> void:
	_names.hide_place(place)


## How far its name was moved, not to touch the others.
func get_name_shift(place: String) -> Vector2:
	return _names.get_shift(place)


func _lay_out() -> void:
	GameScreen.lay_bar(_play, PLAY_SIDE_GAP)


func _open_sound(is_open: bool) -> void:
	_sound.visible = is_open
	_wheel.is_dark = is_open


func _mute(is_muted: bool, is_kept := false) -> void:
	_is_muted = is_muted
	_sound.is_off = is_muted
	_sound.text = "Son coupé" if is_muted else "Son"
	AudioServer.set_bus_mute(0, is_muted)
	if is_kept:
		var memory := ConfigFile.new()
		memory.set_value("son", "coupe", is_muted)
		memory.save(SOUND_PATH)


func _draw_skip() -> void:
	PlaceNames.draw_bubble(_skip, "Un appui pour passer", Vector2(_skip.size.x / 2.0, _skip.size.y - 34.0))
