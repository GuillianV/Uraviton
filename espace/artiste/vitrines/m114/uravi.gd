# The picture of one Uravi on a sheet, with the light of the workshop.
class_name BallPicture
extends RefCounted


## Puts the picture on the paper. Gives the view that takes it, to add to the scene.
static func make(on: Control, id: String, size: float, middle: Vector2) -> SubViewport:
	var workshop: Node = load("res://interface/feuille_atelier.tscn").instantiate()
	var view: SubViewport = workshop.get_node("Vue")
	workshop.remove_child(view)
	workshop.free()
	view.size = Vector2i.ONE * 256
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.material_override = Balls.get_look(id)
	ball.rotation = Vector3(0.5, 0.6, 0.2)
	ball.scale = Vector3.ONE * 0.98
	view.get_node("Rangees").add_child(ball)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = view.get_texture()
	picture.size = Vector2.ONE * size
	picture.position = middle - picture.size / 2.0
	on.add_child(picture)
	return view
