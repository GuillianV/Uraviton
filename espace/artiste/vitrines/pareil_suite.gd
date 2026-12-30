# Like pareil.gd, for what changes during a game: the seven balls, each in a new game on the same level, as after the home island, then the party at the mast.
extends "res://vitrines/pareil.gd"

const PARTY := 8  # pictures, 0.1 s apart


func _ready() -> void:
	super()
	_names = Balls.NAMES.keys() + range(PARTY).map(func(i: int) -> String: return "fete_%d" % i)


func _show(name_: String) -> void:
	if name_ in Balls.NAMES:
		_start_again(name_)
		_show_place(PLACES.virage if name_ == "galet" else PLACES.droite)
	elif name_ == "fete_0":
		_show_mast(false)
		_game._finish.celebrate()


## As GameLoader does it: the level leaves one game for another.
func _start_again(ball_id: String) -> void:
	var level: Level = _game.level
	_game.remove_child(level)
	_game.queue_free()
	_game = load("res://principal.tscn").instantiate()
	_game.level = level
	_game.get_node("Bille/Dessin").set_surface_override_material(0, Balls.get_look(ball_id))
	add_child(_game)
	_game.set_physics_process(false)
	_game.get_node("Bille").freeze = true
