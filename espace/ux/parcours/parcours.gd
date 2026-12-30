# Goes through every screen of the real game with a finger, from the first day, and keeps a picture of each. Prints the zones of the finger on each screen.
# With a third argument "nu", also each picture without anything over it, to draw a proposal on.
# Pictures: python espace/ux/parcours.py DOSSIER 360x614,390x844,932x516 [nu]
extends Node3D

const FEATS: Array[String] = ["grand_vol", "mur", "sans_chute", "minute"]

var _folder := ""
var _number := 0


func _ready() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	GameScreen.density = float(OS.get_cmdline_user_args()[1])  # else a sharp phone is taken for a tablet
	var home: Home = load("res://accueil/accueil.tscn").instantiate()
	home.memory = GameMemory.new("user://ux_parcours.json")
	add_child(home)
	await _wait(1.0)
	await _keep("ile_premier_jour")
	await _tap(home.get_node("AccueilBoutons/Roue"))
	await _wait(0.5)
	await _keep("ile_roue")
	await _tap(home.get_node("AccueilBoutons/Roue"))
	await _tap(home.get_node("AccueilBoutons/Jouer"))
	await _wait(0.3)
	await _keep("ile_bille_roule")
	await _wait(3.0)
	await _keep("carte_vide")
	await _tap(home.get_node("FeuilleNiveau").find_child("Principal", true, false))
	await _keep("chargement")
	var game: Node = await _find_game()
	await _wait(1.0)
	await _keep("jeu_depart")
	await _finish(game, 71.32, "fin_premiere")
	await _tap(game.get_node("Resultat").find_child("Principal", true, false))
	await _wait(1.0)
	await _finish(game, 64.05, "fin_record")
	await _tap(game.get_node("Resultat").find_child("Retour", true, false))
	home = null
	while not home:
		await get_tree().process_frame
		for child in get_children():
			if child is Home:
				home = child
	await _wait(1.5)
	await _keep("ile_apres")
	home._go_to("atelier")
	await _wait(1.5)
	await _keep("atelier")
	await _tap(home.get_node("FeuilleAtelier").find_child("Retour", true, false))
	await _wait(1.0)
	home._go_to("arbre")
	await _wait(1.5)
	await _keep("arbre_un")
	await _tap(home.get_node("FeuilleArbre").find_child("Retour", true, false))
	for feat in FEATS:
		home.memory.add_feat(feat)
	await _wait(1.0)
	home._go_to("arbre")
	await _wait(1.5)
	await _keep("arbre_plein")
	await _tap(home.get_node("FeuilleArbre").find_child("Retour", true, false))
	await _wait(1.0)
	home._go_to("atelier")
	await _wait(1.5)
	await _keep("atelier_plein")
	await _tap(home.get_node("FeuilleAtelier").find_child("Retour", true, false))
	await _wait(1.0)
	home.memory.add_time(1, 59.4)
	home._go_to("ilot")
	await _wait(1.5)
	await _keep("carte_temps")
	get_tree().quit(0)


func _find_game() -> Node:
	while true:
		await get_tree().process_frame
		for child in get_children():
			if child.has_node("EcranJeu") and child.has_node("Resultat"):
				return child
	return null


func _finish(game: Node, time_s: float, name: String) -> void:
	var finish: Node3D = game._finish
	var ball: Node3D = game.get_node("Bille")
	game._is_running = true
	game._time_s = time_s
	await _wait(0.3)
	await _keep("jeu_" + name)
	game._time_s = time_s
	ball.go_to(finish.global_position + Vector3(0, 0.6, 3.0))
	await _wait(0.2)
	if not game._is_finished:
		game._time_s = time_s
		game._end()
	await _wait(0.5)
	await _keep(name + "_05s")
	await _wait(2.0)
	await _keep(name)


func _tap(zone: Control) -> void:
	var to_glass := get_window().get_final_transform()
	var at: Vector2 = to_glass * zone.get_global_rect().get_center()
	for is_down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = is_down
		Input.parse_input_event(touch)
		await _wait(0.1)


func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout


func _is_seen(control: Control) -> bool:
	return control.is_visible_in_tree()


func _keep(name: String) -> void:
	await RenderingServer.frame_post_draw
	_number += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_folder, _number, name])
	var screen := get_viewport().get_visible_rect().size
	if OS.get_cmdline_user_args().size() > 2:
		await _keep_bare(name)
	print("ECRAN %s, dessin %s, un = %.3f px" % [name, screen, get_window().get_final_transform().get_scale().x])
	for zone: Control in find_children("*", "TouchZone", true, false).filter(_is_seen):
		if zone.get_global_rect().intersects(Rect2(Vector2.ZERO, screen)):
			print("  zone %s/%s %s" % [zone.owner.name if zone.owner else "?", zone.name, zone.get_global_rect()])


func _keep_bare(name: String) -> void:
	var layers := find_children("*", "CanvasLayer", true, false).filter(func(layer: CanvasLayer) -> bool: return layer.visible)
	for layer: CanvasLayer in layers:
		layer.hide()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/nu_%02d_%s.png" % [_folder, _number, name])
	for layer: CanvasLayer in layers:
		if is_instance_valid(layer):
			layer.show()
