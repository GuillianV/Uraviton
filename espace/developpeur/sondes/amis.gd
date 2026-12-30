# The island with the friends, then the tab « Amis » without a friend, with a false page. Played by amis.sh.
extends Node


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	GameScreen.density = float(OS.get_cmdline_user_args()[1])
	var file := FileAccess.open("user://amis.json", FileAccess.WRITE)
	file.store_string("{\"feats\":[\"arrivee\"],\"times\":{\"1\":[{\"day\":\"2026-12-29\",\"time_s\":27.13}]}}")
	file.close()
	var home: Home = load("res://accueil/accueil.tscn").instantiate()
	home.memory = GameMemory.new("user://amis.json")
	add_child(home)
	await home.prepare()
	_say({"type": "etat", "joueur": {"pseudo": "Lou"}, "memoire": "", "apres": null})
	await _wait(2.0)
	await _save(folder + "/ile.png")
	home._roll_to("ilot")
	await _wait(4.0)
	home._card.show_tab(LevelCard.Tab.FRIENDS)
	_say({"type": "liste", "laquelle": "amis", "niveau": 1, "parcours": 1, "resultat": "seul", "lignes": [{"rang": 1, "pseudo": "Lou", "boule": "rouge", "temps_cs": 2713, "moi": true}]})
	await _wait(1.0)
	await _save(folder + "/onglet.png")
	get_tree().quit(0)


func _say(message: Dictionary) -> void:
	AccountPage.hear(JSON.stringify(message))


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout
