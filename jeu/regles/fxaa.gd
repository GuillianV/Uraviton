# Lays fxaa.gdshader over the 3D picture, under everything that is written or touched, which stays sharp. For a window with msaa_3d at 0.
# One more copy of the picture (made by Godot for the shader to read it), then one pass over the screen. Hidden, it costs neither.
extends CanvasLayer


func _init() -> void:
	layer = -1
	var sheet := ColorRect.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -1)  # one more on each side: the size of the game has no decimals, the one of the screen may
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = preload("fxaa.gdshader")
	add_child(sheet)
