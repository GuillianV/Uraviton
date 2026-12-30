# The second board of the feats (espace/artiste/hauts_faits.md): the home island with what was won. Pictures put together by espace/artiste/hauts_faits_2.py.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/hauts_faits_2.tscn 0.9 garde=photos|trophees vue=ile|pres [photos=DOSSIER] [bille=or|rouge]
extends Node3D

@onready var _camera: HomeCamera = $Camera


func _ready() -> void:
	var options := {"garde": "photos", "vue": "ile", "photos": "", "bille": "rouge"}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	GameScreen.density = 3.0  # one phone with fine pixels, not a large screen
	var home: Node3D = load("res://art/accueil/ile_accueil.tscn").instantiate()
	home.set_script(load("res://vitrines/hauts_faits_garde.gd"))
	home.kept = options.garde
	home.ball_look = options.bille
	if options.photos:
		for i in range(1, 7):
			if not FileAccess.file_exists("%s/%d.png" % [options.photos, i]):
				break  # an empty place on the line: more to win
			var picture := Image.load_from_file("%s/%d.png" % [options.photos, i])
			picture.generate_mipmaps()
			home.pictures.append(ImageTexture.create_from_image(picture))
	add_child(home)
	home.set_stage(1)
	home.show_balls(["jaune", "bleue", "galet"] as Array[String], "ballon")
	var places := HomePlaces.find_in(home)
	var flat := Vector2(0.0, 0.8) if options.vue == "ile" else Vector2(1.5, 0.9)
	$Boule.position = places.put_on_ground(flat) + Vector3.UP * places.get_ball_radius(flat)
	if options.vue == "ile":
		_camera.use(_camera.get_island_view())
	else:
		var height := get_viewport().get_visible_rect().size.y
		_camera.use(_camera._look(home.MIDDLE, {"from": Vector3(-0.6, 6.2, 12.0), "to": Vector3(0.0, 1.1, 0.0)}, 1290.0, height))
