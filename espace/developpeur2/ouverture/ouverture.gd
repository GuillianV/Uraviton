# The picture of the page before the game: the island without any button, the very first time, or with the workshop and the book after a first finish. Used by ouverture.sh.
extends Node3D


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	await get_tree().create_timer(0.3).timeout
	var home := preload("res://accueil/accueil.tscn").instantiate()
	home.memory = GameMemory.new("user://ouverture.json")
	if OS.get_cmdline_user_args()[1] == "atelier":
		home.memory.add_feat(GameMemory.FIRST_FINISH, 1)
	add_child(home)
	await get_tree().create_timer(3.0).timeout
	home.get_node("AccueilBoutons").hide()
	await get_tree().create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder + "/ile.png")
	get_tree().quit(0)
