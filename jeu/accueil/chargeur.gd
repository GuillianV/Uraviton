# Makes the game ready behind the home island, one step at a time. Goes from the island to the game and back, with the level: it is built only once.
class_name GameLoader
extends RefCounted

const GAME := "res://principal.tscn"
const HOME := "res://accueil/accueil.tscn"
const FIRST_LEVEL: String = preload("res://regles/partie.gd").FIRST_LEVEL

var level_path := ""
var is_ready := false

var _game: PackedScene  # both are kept, and what they draw with
var _home: PackedScene
var _level: Level  # null while the game has it


func _init(path: String) -> void:
	level_path = path


## Nothing more to do once is_ready.
func do_step() -> void:
	if not _home:
		_home = load(HOME)  # quick while the island is there
	elif not _game:
		_game = load(GAME)
	elif not _level:
		_level = Level.begin(level_path)
	else:
		is_ready = is_ready or not _level.build_step()


## The whole game, whatever was left to do. The island again when the level has a problem: nobody could leave a game without a finish.
func take_game(memory: GameMemory) -> Node3D:
	while not is_ready:
		do_step()
	if _level.problems:
		return take_home(memory, null)
	var game := _game.instantiate()  # not before: it reads the choice of the sound when it is made
	game.memory = memory
	game.loader = self
	game.level = _level
	_level = null
	return game


## The island, for the game that is left. level: out of the tree, or null.
func take_home(memory: GameMemory, level: Level) -> Node3D:
	if level:
		_level = level
	if not _home:
		_home = load(HOME)
	var home := _home.instantiate()
	home.memory = memory
	home.loader = self
	return home


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_level):
		_level.free()
