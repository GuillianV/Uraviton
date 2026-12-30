# Draws once each thing of a new scene, wherever it is, while the loading screen hides it: the graphics card prepares what it has never drawn, and that freezes the game.
# One of each shape and matter is enough. begin() before the picture, end() after it: nothing is left changed.
class_name FirstDrawing
extends RefCounted

const EVERYWHERE_M := 16384.0  # the largest that Godot takes: the thing counts as in view

var _changed: Array[Array] = []  # [part, margin, begin, end] as they were
var _speck := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))


func begin(scene: Node) -> void:
	var known := {}
	for part: GeometryInstance3D in scene.find_children("*", "GeometryInstance3D", true, false):
		var kind := _get_kind(part)
		if kind in known or not part.is_visible_in_tree():
			continue
		known[kind] = true
		_changed.append([part, part.extra_cull_margin, part.visibility_range_begin, part.visibility_range_end])
		part.extra_cull_margin = EVERYWHERE_M
		part.visibility_range_begin = 0.0
		part.visibility_range_end = 0.0


func end() -> void:
	for row in _changed:
		if is_instance_valid(row[0]):
			row[0].extra_cull_margin = row[1]
			row[0].visibility_range_begin = row[2]
			row[0].visibility_range_end = row[3]
	_changed.clear()


## Comes back once the card has drawn all it was given. Without this, the game is ahead of it and believes that the pictures are quick.
func wait_for_card() -> void:
	_speck.get_image()  # one point, read back from the card


func count() -> int:
	return _changed.size()


func _get_kind(part: GeometryInstance3D) -> Array:
	var shape: Mesh
	var matters := [part.material_override]
	if part is MultiMeshInstance3D:
		shape = part.multimesh.mesh if part.multimesh else null
	elif part is MeshInstance3D:
		shape = part.mesh
		for i in part.get_surface_override_material_count():
			matters.append(part.get_surface_override_material(i))
	else:
		matters.append(part)  # of another sort: each one
	return [part.get_class(), shape, matters]
