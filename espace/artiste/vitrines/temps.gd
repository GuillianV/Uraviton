# How long the island takes to come, in the real game: read, put in the tree (it sows its grass there), bake_ground(), first pictures. Prints it.
# Argument: v9, the island of today instead of the living one. In a copy: jeu, vitrines beside its scenes, --import, then alone on the machine:
# xvfb-run -a godot --audio-driver Dummy --path COPY --rendering-method gl_compatibility --resolution 390x665 res://vitrines/temps.tscn
extends Node3D

var _marks: Array[Array] = []


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://niveaux/tutoriel.json"))
	var decor := "res://art/ile.tscn" if "v9" in OS.get_cmdline_user_args() else "res://art/ile_vivante.tscn"
	data.erase("decor")
	_mark("")
	var level := Level.from_data(data)
	_mark("niveau sans décor")
	var island: Node3D = load(decor).instantiate()
	level.add_child(island)
	_mark("lire l'île")
	var game: Node3D = load("res://principal.tscn").instantiate()
	_mark("lire le jeu")
	game.level = level
	add_child(game)
	_mark("entrer dans l'arbre")
	if island.has_method("bake_ground"):
		island.bake_ground(level)
		_mark("bake_ground")
	for i in 3:
		await RenderingServer.frame_post_draw
	_mark("trois premières images")
	var parts := PackedStringArray()
	for i in range(1, _marks.size()):
		parts.append("%s %d ms" % [_marks[i][0], _marks[i][1] - _marks[i - 1][1]])
	print("TEMPS %s : %s" % [decor.get_file(), " ; ".join(parts)])
	if OS.has_feature("web"):  # stays open to be looked at
		return
	get_tree().quit()


func _mark(what: String) -> void:
	_marks.append([what, Time.get_ticks_msec()])
