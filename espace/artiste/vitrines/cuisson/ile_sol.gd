# Version E: the things of version B in the light of today, without a shadow, on the baked ground of version C.
extends "res://vitrines/cuisson/ile_cuite.gd"


func _ready() -> void:
	_light = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "lumiere.json"))
	_ground = ImageTexture.create_from_image(Image.load_from_file(FOLDER + "sol.webp"))
	var groups := {}
	for thing: Array in JSON.parse_string(FileAccess.get_file_as_string(FULLER)).objets:
		_add_to(groups, thing)
	for key: Array in groups:
		_add_all(key[0], groups[key])
