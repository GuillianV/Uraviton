# The home island: the first day, with the book and its name, the book open. One second each.
extends Node

const HOME := preload("res://accueil/accueil.tscn")
var _home: Node


func _ready() -> void:
	GameScreen.density = 2.0
	_open(0)
	await _wait(1.0)
	_home.free()
	_open(1)
	await _wait(1.0)
	_home._go_to("arbre")


func _open(stage: int) -> void:
	var path := "user://prises_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	if stage:
		for feat in ["arrivee", "minute"]:
			memory.add_feat(feat)
		memory.add_time(1, 47.3)
		memory.add_time(1, 52.18)
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	DirAccess.remove_absolute(path)


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
