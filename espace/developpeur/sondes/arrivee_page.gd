# Added to a copy of the game by espace/developpeur/arrivee.py: the ball touches the mast with as many new feats as window.faits says. window.arrivee: when, and how long the game's own work took.
extends Node


func _physics_process(_delta: float) -> void:
	var asked: Variant = JavaScriptBridge.eval("window.faits ?? -1")
	var game := get_tree().current_scene
	if asked == null or asked < 0 or not game or game is Home:
		return
	JavaScriptBridge.eval("window.faits = -1", true)
	var all := Feats.ALL.keys()
	var kinds := {0: [], 3: ["arrivee", "minute", "sans_chute"], 6: all}
	var wanted: Array = kinds[int(asked)]
	# Only now, so that what was drawn until here is what a new player sees.
	game.memory.feats.assign(all.filter(func(feat: String) -> bool: return feat not in wanted))
	game._feats.done.assign(all)
	game._time_s = 30.0
	game._is_running = true
	game.set_physics_process(false)
	var ball: RigidBody3D = game.get_node("Bille")
	ball.go_to(game.level.finish.place)
	game.get_node("Camera").place_behind(game.level.finish.heading)
	var part: String = JavaScriptBridge.eval("window.partie || ''")
	if part.begins_with("chauffe"):  # all of it drawn once before: is the first time what is long?
		var warm: Array[String] = []
		warm.assign(all)
		game.get_node("Resultat").show_result(30.0, 0.0, warm)
		game.get_node("Resultat")._slide_cards(1.0)
		for i in 5:
			await get_tree().process_frame
		game.get_node("Resultat").close()
	for i in 90:  # the place itself is drawn first: its own first picture is not the question
		await get_tree().process_frame
	JavaScriptBridge.eval("window.avant = performance.now(); performance.mark('avant')", true)
	var began := Time.get_ticks_usec()
	match part:  # one thing alone, to find what is long
		"fete":
			game._finish.celebrate()
		"feuille":
			game.get_node("Resultat").show_result(30.0)
		"memoire":
			game.memory.add_time(1, 30.0)
		"rien":
			pass
		"cartes", "chauffe_cartes":
			var feats: Array[String] = []
			feats.assign(all)
			game.get_node("Resultat").show_result(30.0, 0.0, feats)
		"faits":
			game.memory.feats.clear()
			for feat: String in all:
				game.memory.add_feat(feat, 1)
		_:
			game._end()
	JavaScriptBridge.eval("window.arrivee = [performance.now(), %f]" % ((Time.get_ticks_usec() - began) / 1000.0), true)
	game.set_physics_process(not part)  # else the ball, at the mast, would end the game in its turn
