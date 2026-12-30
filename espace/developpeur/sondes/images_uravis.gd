# Makes the pictures of the end cards, jeu/art/boules/images/, from the real materials, light and side of the workshop. Played by images_uravis.sh.
extends Control

const SIZE_PX := 128.0  # 46 pixels of the game on the phones of the user: 120 and 128


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	for id: String in FeatCard.PICTURES:
		var picture := UraviPicture.new()
		add_child(picture)
		picture.size = Vector2.ONE * SIZE_PX / get_viewport().get_final_transform().get_scale().x
		picture.show_ball(id)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := picture.texture.get_image()
		assert(image.get_size() == Vector2i.ONE * int(SIZE_PX))
		image.save_png("%s/%s.png" % [folder, id])
		picture.free()
	get_tree().quit(0)
