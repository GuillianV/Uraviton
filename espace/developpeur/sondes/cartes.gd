# The real cards of 1, 3 and 6 feats at the end of a game, and one picture on their way down. Played by cartes.sh.
extends Node3D

const CASES := {"1": ["grand_vol"], "3": ["sans_chute", "minute", "arrivee"], "6": ["grand_vol", "mat_en_vol", "mur", "sans_chute", "minute", "arrivee"]}


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	GameScreen.density = float(OS.get_cmdline_user_args()[1])
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	game.memory = GameMemory.new("user://cartes.json")
	add_child(game)
	await _wait(0.5)
	game._is_running = true
	game._time_s = 33.4
	var ball: RigidBody3D = game.get_node("Bille")
	ball.go_to(game._finish.global_position + Vector3(0, 0.6, 3.0))
	await _wait(0.1)
	ball.linear_velocity = Vector3(0, 0, -6.0)
	await _wait(4.5)
	var sheet: CanvasLayer = game.get_node("Resultat")
	for title: String in CASES:
		var feats: Array[String] = []
		feats.assign(CASES[title])
		sheet.show_result(33.4, 38.2, feats)
		if title == "3":
			await _wait(1.7)
			await _save(folder + "/route_3.png")
		await _wait(2.5)
		await _save(folder + "/cartes_%s.png" % title)
		print("cartes %s, bas %.0f, feuille %.0f" % [title, sheet._cards_bottom, sheet.get_node("Papier").get_global_rect().position.y])
	get_tree().quit(0)


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout
