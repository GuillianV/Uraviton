# The sheets of the island at full height (M162): the workshop with another ball shown, the list, the detail. For TAILLES=... espace/artiste/regarder.py, from a copy of the game that has it in prises/.
extends Node

const HOME := preload("res://accueil/accueil.tscn")

var _home: Node


func _ready() -> void:
	GameScreen.density = 2.0
	var path := "user://prises_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	for feat: String in Feats.ALL:
		memory.add_feat(feat, 1)
	memory.add_time(1, 47.3)
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	DirAccess.remove_absolute(path)
	await _wait(1.0)
	_home._go_to("atelier")
	await _wait(1.0)
	_home._sheet._show_ball("pasteque")
	await _wait(1.0)
	_home._go_back()
	_home._go_to("arbre")
	await _wait(2.0)
	_home._sheet._show_detail("minute")


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
