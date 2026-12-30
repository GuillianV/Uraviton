# Added as an autoload to a copy of the game by lourd.py: does what window.fais asks, by the same calls as a finger, at the picture that follows. window.fait: when.
extends Node


func _process(_delta: float) -> void:
	var asked: String = JavaScriptBridge.eval("var asked = window.fais || ''; window.fais = ''; asked")
	if not asked:
		return
	JavaScriptBridge.eval("window.fait = performance.now()", true)
	var scene := get_tree().current_scene
	match asked:
		"rien":
			pass
		"carte":
			scene._roll_to("ilot")
		"jouer":
			scene.get_node("FeuilleNiveau").play_pressed.emit()
		"atelier", "arbre":
			scene._go_to(asked)
		"boule":
			scene.get_node("FeuilleAtelier")._show_ball("agate" if "agate" in scene.memory.balls else "bleue")
		"detail":
			var sheet := scene.get_node("FeuilleArbre")
			for feat: String in scene.memory.feats:
				if Feats.ALL[feat].ball:
					sheet._show_detail(feat)
					break
		"ferme":
			scene._go_back()
		"choc":
			scene.get_node("Choc").play(scene.get_node("Bille").global_position, Vector3.BACK, 12.0)
			scene.get_node("Sons").hit(12.0)
		"relais":
			scene.get_node("Bille").go_to(scene.level.relays[0].place)
			scene.get_node("Camera").place_behind(scene.level.relays[0].heading)
		"chute":
			scene.get_node("Bille").go_to(scene.get_node("Bille").global_position + Vector3.DOWN * 60.0)
		"recommencer":
			scene.get_node("EcranJeu").restart_pressed.emit()
		"au_pied":  # the place itself is drawn first
			scene.get_node("Bille").go_to(scene.level.finish.place - scene.level.finish.way * 6.0)
			scene.get_node("Camera").place_behind(scene.level.finish.heading)
		"mat":  # with the six feats, the heaviest finish
			scene._feats.done.assign(Feats.ALL.keys())
			scene._time_s = 30.0
			scene._is_running = true
			scene.get_node("Bille").go_to(scene.level.finish.place)
		"rejouer":
			scene.get_node("Resultat").restart_pressed.emit()
		"retour":
			scene.get_node("Resultat").back_pressed.emit()
