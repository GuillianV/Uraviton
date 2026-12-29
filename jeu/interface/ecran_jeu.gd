# Always on the screen while playing: the time, and the buttons to start again and to cut the sound. The sound button works alone and is remembered.
extends CanvasLayer

const MEMORY_PATH := "user://son.cfg"

signal restart_pressed

@onready var _sound_button: TouchButton = $Son


func _ready() -> void:
	var memory := ConfigFile.new()
	memory.load(MEMORY_PATH)  # no file the first time: the sound is on
	_mute(memory.get_value("son", "coupe", false))
	$Recommencer.tapped.connect(restart_pressed.emit)
	_sound_button.tapped.connect(func() -> void:
		_mute(not _sound_button.is_off)
		memory.set_value("son", "coupe", _sound_button.is_off)
		memory.save(MEMORY_PATH))


func show_time(time_s: float) -> void:
	$Temps.show_time(time_s)


func _mute(is_mute: bool) -> void:
	_sound_button.is_off = is_mute
	AudioServer.set_bus_mute(0, is_mute)
