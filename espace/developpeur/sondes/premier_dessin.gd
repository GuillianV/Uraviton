# The first drawing (jeu/regles/premier_dessin.gd) leaves the picture as it was: the same places, time stopped, before and after it, compared point by point.
# Copy with its scene in jeu/tests/ of a copy of the game. xvfb-run godot --path COPY --rendering-method gl_compatibility res://tests/premier_dessin.tscn -- FOLDER
extends Node

const SHARES: Array[float] = [0.0, 0.2, 0.4, 0.6, 0.8, 0.97]


func _ready() -> void:
	get_window().size = Vector2i(360, 614)
	var folder := OS.get_cmdline_user_args()[0]
	var game: Node = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	await _wait(20)
	game.set_physics_process(false)
	Engine.time_scale = 0.0
	var points: Array[Vector3] = game.level.get_points()
	var failures := 0
	for share in SHARES:
		var i := mini(int(share * points.size()), points.size() - 2)
		var way := points[i + 1] - points[i]
		game.get_node("Bille").go_to(points[i])
		game.get_node("Camera").place_behind(atan2(-way.x, -way.z))
		await _wait(6)
		var before := await _take()
		var again := await _take()
		var first := FirstDrawing.new()
		first.begin(game)
		var count := first.count()
		var during := await _take()
		first.end()
		var after := await _take()
		before.save_png("%s/avant_%02d.png" % [folder, share * 100])
		after.save_png("%s/apres_%02d.png" % [folder, share * 100])
		var gaps := [_count_gaps(before, again), _count_gaps(before, during), _count_gaps(before, after)]
		print("à %d %% du chemin, %d choses dessinées ; points changés : sans rien faire %d, pendant %d, après %d" % [share * 100, count, gaps[0], gaps[1], gaps[2]])
		failures += int(gaps[2] > gaps[0])
	get_tree().quit(1 if failures else 0)


func _wait(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _take() -> Image:
	await _wait(2)
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _count_gaps(a: Image, b: Image) -> int:
	var one := a.get_data()
	var two := b.get_data()
	var step := one.size() / (a.get_width() * a.get_height())
	var count := 0
	for i in range(0, one.size(), step):
		count += int(one.slice(i, i + step) != two.slice(i, i + step))
	return count
