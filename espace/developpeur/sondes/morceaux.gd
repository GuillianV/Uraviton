# How long each piece of a change of scene takes, without a screen. Copy it with a scene that holds it into jeu/tests/, run the scene, then remove both.
extends Node
var t := 0
func lap(what: String) -> void:
	print("%s : %.1f ms" % [what, (Time.get_ticks_usec() - t) / 1000.0]); t = Time.get_ticks_usec()
func _ready() -> void:
	var loader := GameLoader.new(GameLoader.FIRST_LEVEL)
	var m := GameMemory.new("user://pieces.json")
	t = Time.get_ticks_usec()
	loader.do_step(); lap("lire principal.tscn")
	var n := 0
	while not loader.is_ready:
		loader.do_step(); n += 1
	lap("construire le niveau, %d étapes" % n)
	for i in 3:
		var g = loader.take_game(m); lap("instancier la partie")
		add_child(g); lap("la mettre dans l'arbre")
		await get_tree().process_frame
		await get_tree().process_frame
		t = Time.get_ticks_usec()
		var level = g.level
		g.remove_child(level); lap("retirer le niveau")
		var h = loader.take_home(m, level); lap("instancier l'île")
		remove_child(g); lap("retirer la partie")
		add_child(h); lap("mettre l'île")
		g.free(); lap("détruire la partie")
		await get_tree().process_frame
		await get_tree().process_frame
		t = Time.get_ticks_usec()
		h.free(); lap("détruire l'île")
	get_tree().quit()
