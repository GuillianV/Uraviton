# The pictures of the board of the feats (docs/artiste/hauts_faits/planche.jpg), put together by espace/artiste/hauts_faits.py (photos: all of them again). Nothing of it is in the game.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/hauts_faits.tscn 0.9 vue=ile|pres|liste|cache|gagne|nu [ouvre=0..1]
extends Node3D

@onready var _camera: HomeCamera = $Camera


func _ready() -> void:
	var options := {"vue": "ile", "ouvre": "0"}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	GameScreen.density = 3.0  # one phone with fine pixels, not a large screen
	var home: Node3D = load("res://art/accueil/ile_accueil.tscn").instantiate()
	home.set_script(load("res://vitrines/hauts_faits_ile.gd"))
	add_child(home)
	if options.vue in ["gagne", "nu"]:
		home.fresh_tree = "ilot1"
		home.has_buds = options.vue == "gagne"
		home.fresh_opening = float(options.ouvre)
	home.alone = options.vue == "pres"
	home.set_stage(1)
	home.show_balls(["jaune", "bleue", "galet"] as Array[String], "ballon")
	var places := HomePlaces.find_in(home)
	var flat := Vector2(0.0, 0.8)
	$Boule.position = places.put_on_ground(flat) + Vector3.UP * places.get_ball_radius(flat)
	var draw: Control = $Dessus/Dessin
	draw.view = options.vue
	draw.camera = _camera
	draw.home = home
	var height := get_viewport().get_visible_rect().size.y
	match options.vue:
		"ile":
			_camera.use(_camera.get_island_view())
		"liste", "cache":
			_look_at_tree(home, "ile", 150.0, 520.0)
			var sheet: Sheet = load("res://interface/feuille.tscn").instantiate()
			sheet.set_script(load("res://vitrines/hauts_faits_feuille.gd"))
			add_child(sheet)
			sheet.show_all(6 if options.vue == "cache" else 4)
		"pres":
			_look_at_tree(home, "ile", height, 1330.0)
		"gagne", "nu":
			_look_at_tree(home, "ilot1", height, 1500.0)
	draw.queue_redraw()


## The tree in the middle of what is left above a sheet.
func _look_at_tree(home: Node3D, tree: String, shown_px: float, focal_px: float) -> void:
	var foot: Vector3 = home.get_foot(tree)
	var size := 1.0 if tree == "ile" else 0.76
	_camera.use(_camera._look(foot, {"from": home.get_eye(tree) - foot, "to": Vector3(0.0, 1.9 * size, 0.0)}, focal_px, shown_px))
