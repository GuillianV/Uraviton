# The picture of one Uravi on a sheet, with the light and the side of the workshop. Taken once for each Uravi shown, at its size: set it first.
class_name UraviPicture
extends TextureRect

const WORKSHOP := preload("res://interface/feuille_atelier.tscn")
const TURN := preload("res://interface/feuille_atelier.gd").TURN
const BALL_SHARE := 0.98  # of the picture

var _view: SubViewport
var _ball := MeshInstance3D.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	var workshop := WORKSHOP.instantiate()
	_view = workshop.get_node("Vue")
	_view.owner = null
	workshop.remove_child(_view)
	workshop.free()
	_ball.mesh = SphereMesh.new()
	_ball.rotation = TURN
	_ball.scale = Vector3.ONE * BALL_SHARE
	_view.get_node("Rangees").add_child(_ball)
	add_child(_view)
	texture = _view.get_texture()


func show_ball(id: String) -> void:
	_view.size = Vector2i.ONE * ceili(size.x * get_viewport().get_final_transform().get_scale().x)
	_ball.material_override = Balls.get_look(id)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
