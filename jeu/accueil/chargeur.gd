# Makes the game ready behind the home island, one step at a time, so that « Jouer » opens it at once.
class_name GameLoader
extends RefCounted

const GAME := "res://principal.tscn"
const FIRST_LEVEL: String = preload("res://regles/partie.gd").FIRST_LEVEL

var is_ready := false

var _level_path := ""
var _scene: PackedScene
var _level: Level


func _init(level_path: String) -> void:
	_level_path = level_path


## Nothing more to do once is_ready.
func do_step() -> void:
	if not _scene:
		_scene = load(GAME)
	elif not _level:
		_level = Level.begin(_level_path)
	else:
		is_ready = is_ready or not _level.build_step()


## The whole game, whatever was left to do. Only once.
func take_game(memory: GameMemory) -> Node3D:
	while not is_ready:
		do_step()
	var game := _scene.instantiate()  # not before: it reads the choice of the sound when it is made
	game.memory = memory
	if _level.problems.is_empty():
		game.level = _level
		_level = null
	return game


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_level):
		_level.free()
