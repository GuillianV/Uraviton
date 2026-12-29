# Shows the home island as the game does, for our pictures only: -- etape=0|1 vue=ile|atelier|arbre|ilot|roule [boule=x,z] (docs/developpeur/accueil.md).
extends Node3D

const SHEET_PX := {"atelier": 420.0, "arbre": 458.0, "ilot": 420.0}


func _ready() -> void:
	var options := {"etape": "1", "vue": "ile", "boule": "0,0.8"}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	var home: Node3D = Home.ISLAND.instantiate()
	add_child(home)
	home.set_stage(int(options.etape))
	var places := HomePlaces.find_in(home)
	var place: PackedFloat64Array = options.boule.split_floats(",")
	var flat := Vector2(place[0], place[1])
	$Boule.position = places.put_on_ground(flat) + Vector3.UP * places.get_ball_radius(flat)
	$Boule.scale = Vector3.ONE * places.get_ball_radius(flat) / HomePlaces.BALL_RADIUS_M
	var camera: HomeCamera = $Camera
	var height_px := get_viewport().get_visible_rect().size.y
	match options.vue:
		"ile":
			camera.use(camera.get_island_view(height_px))
		"roule":
			camera.use(camera.get_roll_view(places, "ilot", height_px))
		_:
			camera.use(camera.get_place_view(places, options.vue, height_px, SHEET_PX[options.vue]))
			$Feuille/Papier.offset_top = -SHEET_PX[options.vue]
