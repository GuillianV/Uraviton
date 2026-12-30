# Shows the home island as the game does, for our pictures only: -- etape=0|1 vue=ile|atelier|arbre [boule=x,z] (docs/developpeur/accueil.md).
extends Node3D

const SHEET_PX := {"atelier": 420.0, "arbre": 551.0}


func _ready() -> void:
	var options := {"etape": "1", "vue": "ile", "boule": "0,0.8"}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	var home: Node3D = Home.ISLAND.instantiate()
	add_child(home)
	home.set_stage(int(options.etape))
	home.show_feats(int(options.etape))
	var places := HomePlaces.find_in(home)
	var place: PackedFloat64Array = options.boule.split_floats(",")
	var flat := Vector2(place[0], place[1])
	var radius_m := places.get_ball_radius(flat)
	$Boule.position = places.put_on_ground(flat) + Vector3.UP * radius_m
	$Boule.scale = Vector3.ONE * radius_m / HomePlaces.BALL_RADIUS_M
	var camera: HomeCamera = $Camera
	if options.vue == "ile":
		camera.use(camera.get_island_view())
	else:
		camera.use(camera.get_place_view(places, options.vue, Vector2(0.0, SHEET_PX[options.vue])))
		$Feuille/Papier.offset_top = -SHEET_PX[options.vue]
