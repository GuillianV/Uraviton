# Version B: the drawing of the island (ile.gd), with the fuller list of things.
extends "res://art/ile.gd"

const FULLER := "res://vitrines/cuisson/decor.json"


func _ready() -> void:
	var groups := {}
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FULLER))
	for thing: Array in places.objets:
		_add_to(groups, thing)
	for key: Array in groups:
		_add_all(key[0], groups[key])
