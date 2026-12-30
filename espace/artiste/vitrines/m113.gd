# The home island as the game shows it, with one model of M113. Pictures put together by espace/artiste/m113.py.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/m113.tscn 0.9 objet=un|deux|trois|quatre|livre vue=ile|pres [taille=1.0] [gagnes=time,finish,fall]
extends Node3D

@onready var _camera: HomeCamera = $Camera


func _ready() -> void:
	var options := {"objet": "un", "vue": "ile", "taille": "1.0", "gagnes": ""}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	GameScreen.density = 3.0  # one phone with fine pixels, not a large screen
	var home: Node3D = load("res://art/accueil/ile_accueil.tscn").instantiate()
	home.set_script(load("res://vitrines/m113_ile.gd"))
	home.model = options.objet
	home.size = float(options.taille)
	add_child(home)
	home.set_stage(1)
	home.show_balls(["jaune"] as Array[String], "rouge")
	if options.gagnes:
		var page := BookPage.new()
		add_child(page)
		var kinds: PackedStringArray = options.gagnes.split(",")
		page.show_feats(kinds, home._stand(home.MIDDLE, home.size, home.TURNED_DEG))
	var places := HomePlaces.find_in(home)
	var flat := Vector2(0.0, 0.8)
	$Boule.position = places.put_on_ground(flat) + Vector3.UP * places.get_ball_radius(flat)
	if options.vue == "ile":
		_camera.use(_camera.get_island_view())
		var buttons: CanvasLayer = load("res://interface/accueil_boutons.tscn").instantiate()
		add_child(buttons)
		buttons.show_home("Le jardin")
	else:
		var height := get_viewport().get_visible_rect().size.y
		_camera.use(_camera._look(home.MIDDLE, {"from": Vector3(-1.6, 7.0, 11.6), "to": Vector3(0.0, 1.45, 0.0)}, 1080.0, height))
