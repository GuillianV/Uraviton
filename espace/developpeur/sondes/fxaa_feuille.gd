# Is FXAA really on the screen, on its own from the start, and still there after a sheet has come and gone? And how many pictures does it miss when it is turned on again?
# The number of points that differ from the same picture without smoothing: 0 means that FXAA does nothing.
# Copy this file and its scene to tests/ of a copy of jeu/, --import, then: DOSSIER=/tmp/x xvfb-run -a godot --path COPIE --rendering-method gl_compatibility --resolution 390x844 res://tests/fxaa_feuille.tscn
extends Node

const Smoothing := GameScreen.Smoothing


func _ready() -> void:
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	await _wait(20)
	Engine.time_scale = 0.0  # the wind and the sea stop
	await _wait(3)
	var at_start := await _take("depart_fxaa")
	Engine.time_scale = 1.0
	game.get_node("Resultat").show_result(28.36, 20.02)
	await get_tree().create_timer(0.8).timeout
	await _take("feuille_ouverte")
	game.get_node("Resultat").close()
	await get_tree().create_timer(0.6).timeout
	Engine.time_scale = 0.0
	await _wait(3)
	var after_sheet := await _take("apres_feuille_fxaa")
	GameScreen.smoothing = Smoothing.NONE
	await _wait(3)
	var bare := await _take("sans")
	print("au départ, jamais éteint : ", _count(at_start, bare), " points changés (le vent a bougé entre les deux)")
	print("après la feuille : ", _count(after_sheet, bare), " points changés")
	GameScreen.smoothing = Smoothing.FXAA
	for picture in 3:
		print("rallumé, image ", picture + 1, " : ", _count(await _take(""), bare), " points changés")
	get_tree().quit()


func _wait(pictures: int) -> void:
	for i in pictures:
		await RenderingServer.frame_post_draw


func _take(title: String) -> Image:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if title:
		image.save_png(OS.get_environment("DOSSIER").path_join(title + ".png"))
	return image


func _count(one: Image, other: Image) -> int:
	var count := 0
	for y in one.get_height():
		for x in one.get_width():
			count += int(one.get_pixel(x, y) != other.get_pixel(x, y))
	return count
