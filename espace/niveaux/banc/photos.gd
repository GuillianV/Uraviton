# Photos from the game's camera at rest behind the ball: lieux=name:x:height:z:heading_deg,... dossier=FOLDER
extends Node3D

func _ready() -> void:
	var game: Node3D = load("res://banc/monde.tscn").instantiate()
	add_child(game)
	game.set_physics_process(false)
	var ball: RigidBody3D = game.get_node("Bille")
	var folder := ""
	var places := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("dossier="): folder = argument.trim_prefix("dossier=")
		if argument.begins_with("lieux="): places = argument.trim_prefix("lieux=").split(",")
	for place in places:
		var p := place.split(":")
		ball.go_to(Vector3(float(p[1]), float(p[2]) + 0.5, float(p[3])))
		ball.freeze = true
		for _i in 3:
			await get_tree().physics_frame
		game.get_node("Camera").place_behind(deg_to_rad(float(p[4])))
		for _i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(folder + "/" + p[0] + ".png")
		ball.freeze = false
	get_tree().quit(0)
