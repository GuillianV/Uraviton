# Lays fxaa.gdshader over the 3D picture, under the interface of the game, which stays sharp. For a window with msaa_3d at 0.
# One more copy of the picture (made by Godot for the shader to read it), then one pass over the screen.
extends CanvasLayer


func _init() -> void:
	layer = -1
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = load(get_script().resource_path.get_base_dir().path_join("fxaa.gdshader"))
	add_child(sheet)
