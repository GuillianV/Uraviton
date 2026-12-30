# Makes a picture of the medal of each feat from its drawing in interface/icones_hauts_faits.gd. Played by images.sh.
extends Node

const UNITS := 52.0  # pixels of the game in the picture: the thin smooth edges keep their width


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var view := SubViewport.new()
	view.transparent_bg = true
	view.size = Vector2i.ONE * int(args[1])
	view.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * view.size.x / UNITS)
	add_child(view)
	for one: Dictionary in Feats.ALL.values():
		var paper := Control.new()
		paper.draw.connect(func() -> void: FeatIcons.draw_shapes(paper, one.icon, Vector2.ONE * UNITS / 2.0, UNITS / 2.0 / FeatIcons.PICTURE_HALF))
		view.add_child(paper)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		for i in 3:
			await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				var ink := image.get_pixel(x, y)
				if ink.a > 0.0:  # drawn over nothing, the edges are darkened by their own transparency
					image.set_pixel(x, y, Color(ink.r / ink.a, ink.g / ink.a, ink.b / ink.a, ink.a))
		image.save_png("%s/%s.png" % [args[0], one.icon])
		paper.free()
	get_tree().quit(0)
