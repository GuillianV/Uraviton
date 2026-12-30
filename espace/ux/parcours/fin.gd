# The card of a feat in the real end of a game: the ball is thrown at the mast. One new player per feat.
extends Node3D

func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	GameScreen.density = 3.0
	for feat: String in Feats.ALL:
		var path := "user://fin_%s.json" % feat
		DirAccess.remove_absolute(path)
		var game: Node3D = load("res://principal.tscn").instantiate()
		game.level_path = "res://niveaux/tutoriel.json"
		game.memory = GameMemory.new(path)
		for other: String in Feats.ALL:
			if other != feat:
				game.memory.add_feat(other)
		add_child(game)
		await _wait(0.5)
		game.memory.add_time(1, 38.2)
		game._is_running = true
		game._time_s = 47.6
		game._feats._note(feat)
		var ball: RigidBody3D = game.get_node("Bille")
		var mast: Vector3 = game._finish.global_position
		ball.go_to(mast + Vector3(0, 0.6, 3.0))
		await _wait(0.1)
		ball.linear_velocity = Vector3(0, 0, -6.0)
		for i in 120:
			await get_tree().physics_frame
			if game._is_finished:
				break
		print(feat, " fini par le mât : ", game._is_finished)
		if feat == Feats.ALL.keys()[0]:
			await _wait(1.0)
			await _keep(folder + "/fete.png")
			await _wait(0.75)
			await _keep(folder + "/descend.png")
			await _wait(0.75)
		else:
			await _wait(2.5)
		await _keep(folder + "/fin_%s.png" % feat)
		var card: FeatCard = game.get_node("Resultat/HautFait")
		print("  carte ", card.get_global_rect(), " lignes ", card._lines, " feuille ", game.get_node("Resultat/Papier").get_global_rect(), " écran ", get_viewport().get_visible_rect().size)
		game.free()
	get_tree().quit(0)

func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout

func _keep(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
