# Main scene of a copy of the game, for espace/developpeur/navigateur_memoire.py: the game with a memory, which the page can read in window.memoire.
extends Node

var _told := ""


func _ready() -> void:
	if JavaScriptBridge.eval("location.search") == "?abime":
		FileAccess.open(GameMemory.SAVED_PATH, FileAccess.WRITE).store_string("{\"times\":{\"1\":[{\"ti")
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	game.memory = GameMemory.new()
	add_child(game)


func _process(_delta: float) -> void:
	var memory: GameMemory = get_child(0).memory
	var text := JSON.stringify({"times": memory.best_times(1), "feats": memory.feats, "balls": memory.balls, "ball": memory.ball_id, "stage": memory.stage})
	if text != _told:
		_told = text
		JavaScriptBridge.eval("window.memoire = %s" % text, true)
