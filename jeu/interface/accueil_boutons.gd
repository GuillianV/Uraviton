# What is written over the island: « Jouer », the wheel that opens the sound, and « Compte » with Accounts.are_shown, and the names of the places.
# It knows nothing about the island: it is told where each place is on the screen.
extends CanvasLayer

const SOUND_PATH := "user://son.cfg"  # the same as ecran_jeu.gd: one choice for the whole game

signal play_pressed
signal account_pressed

const PLAY_SIDE_GAP := 24.0

var _is_muted := false

@onready var _play: TouchButton = $Jouer
@onready var _wheel: TouchButton = $Roue
@onready var _sound: TouchButton = $Son
@onready var _account: TouchButton = $Compte
@onready var _names: PlaceNames = $Noms


func _ready() -> void:
	close()
	_play.text = Texts.read("play")
	_sound.text = Texts.read("sound")
	_account.text = Texts.read("account_open")
	get_window().size_changed.connect(_lay_out)
	_lay_out()
	_play.tapped.connect(func() -> void:
		close()  # a second tap starts nothing more
		play_pressed.emit())
	_wheel.tapped.connect(func() -> void: _open_sound(not _sound.visible))
	_account.tapped.connect(func() -> void:
		_open_sound(false)
		account_pressed.emit())
	_sound.tapped.connect(func() -> void: _mute(not _is_muted, true))


## The buttons of the island.
func show_home() -> void:
	close()
	var memory := ConfigFile.new()
	memory.load(SOUND_PATH)  # no file the first time: the sound is on
	_mute(memory.get_value("son", "coupe", false))
	for part: Control in [_play, _wheel, _names]:
		part.show()


## Nothing left on the screen. The names come back with show_home.
func close() -> void:
	_open_sound(false)
	for part: Control in [_play, _wheel, _names]:
		part.hide()


## place: "atelier" or "arbre". at: the point of the screen just above it; can be called at each frame.
func show_place(place: String, at: Vector2) -> void:
	_names.show_place(place, at)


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
	_account.visible = is_open and Accounts.are_shown
	_wheel.is_dark = is_open


func _mute(is_muted: bool, is_kept := false) -> void:
	_is_muted = is_muted
	_sound.is_off = is_muted
	AudioServer.set_bus_mute(0, is_muted)
	if is_kept:
		var memory := ConfigFile.new()
		memory.set_value("son", "coupe", is_muted)
		memory.save(SOUND_PATH)
