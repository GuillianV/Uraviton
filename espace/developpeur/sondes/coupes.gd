# Shows what each cut of the bench changes in the picture, and its results with a trial that has no picture. Writes PNG files in the folder given after --.
# In a copy of jeu/ with banc.gd, compte.gd, fxaa.gd, fxaa.gdshader and trajet.json (as banc.py makes it) and coupes.gd, coupes.tscn, with a screen, or nothing is drawn:
# xvfb-run -a godot --path COPIE --rendering-method gl_compatibility --resolution 360x614 res://coupes.tscn -- DOSSIER
extends "res://banc.gd"


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	add_child(_screen)
	_phrase = _write("", 20)
	_screen.add_child(_phrase)
	var play: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://trajet.json"))
	_poses = play.poses
	_from_s = play.from_s
	_open_game()
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	set_process(false)
	Engine.time_scale = 0.0  # the wind and the sea wait: only the cut changes the picture
	var whole: Image
	for i in TRIALS.size():
		_cut(TRIALS[i][1])
		_clock_s = _from_s + 3.0
		_place()
		for frame in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		image.save_png("%s/%02d.png" % [folder, i + 1])
		if i == 0:
			whole = image
		var changed := 0
		for y in image.get_height():
			for x in image.get_width():
				var a := image.get_pixel(x, y)
				var b := whole.get_pixel(x, y)
				changed += int(maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b))) > 3.5 / 255.0)
		print("%d %s : %.2f %% des pixels changent" % [i + 1, TRIALS[i][0], 100.0 * changed / (image.get_width() * image.get_height())])
	var lines: Array[Dictionary] = []
	for i in TRIALS.size():
		var line := {"essai": i + 1, "largeur": 360, "hauteur": 614, "doigt": int(i != 4), "dessins": 2, "triangles": 174884, "appels": 140}
		_add_times(line, {"images": 0} if i in [2, 10] else {"images": 300, "mean": 33.3, "median": 33.3, "p95": 41.7, "worst": 116.6, "engine": 12.1, "card": 17.9})
		lines.append(line)
	_given = {2: 4}
	_show_results(lines)
	for frame in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder + "/resultats.png")
	print(JSON.stringify(lines[2]))
	get_tree().quit(0)
