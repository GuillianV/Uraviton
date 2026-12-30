# Takes the picture of the loading screen: the home island of the first day, seen from beside the ball. Run by espace/artiste/affiche.py, which cuts it.
# Arguments: sortie=DOSSIER [taille=390x900] [fois=1.0] [de=x,y,z] [vers=x,y,z] [champ=DEG, over the width] [seule=BALL] [fenetre=x,y,width,height]. Writes one picture for each ball, and vide.png without its ball but with its shadow.
extends Node

const FEW_FRAMES := 4
## In front of the ball, for this picture only: file, x, z, size, turned in degrees.
const FRONT: Array[Array] = [
	["accueil/fleurs_blanches", -0.35, 3.0, 1.0, 20.0], ["ile/herbes_hautes", -1.3, 2.45, 0.5, 0.0], ["objets/touffe", 0.75, 2.75, 0.6, 50.0],
	["accueil/fleurs_bleues", 0.35, 3.75, 0.9, 120.0], ["objets/touffe", -0.65, 3.75, 0.6, 200.0], ["ile/herbes_hautes", 1.75, 2.2, 0.36, 90.0],
]


func _ready() -> void:
	var options := {"sortie": "/tmp", "taille": "390x900", "fois": "1.0", "de": "1.7,3.8,6.0", "vers": "-0.35,1.45,-4.0", "champ": "39", "seule": "", "fenetre": ""}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.size = Vector2i(Vector2(int(options.taille.get_slice("x", 0)), int(options.taille.get_slice("x", 1))) * float(options.fois))
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var photo: Node3D = load("res://accueil/photo.tscn").instantiate()
	view.add_child(photo)
	photo.get_node("Feuille").hide()
	var home: Node3D = photo.get_children().filter(func(child: Node) -> bool: return child.has_method("show_feats"))[0]
	home.set_stage(0)
	var ball: MeshInstance3D = photo.get_node("Boule")
	var places := HomePlaces.find_in(home)
	ball.position = places.get_ring() + Vector3.UP * HomePlaces.BALL_RADIUS_M
	ball.scale = Vector3.ONE
	ball.rotation = Vector3(0.35, 0.75, 0.3)
	for line in FRONT:
		var plant: Node3D = load("res://art/%s.glb" % line[0]).instantiate()
		plant.position = places.put_on_ground(Vector2(line[1], line[2]))
		plant.scale = Vector3.ONE * line[3]
		plant.rotation_degrees.y = line[4]
		home.add_child(plant)
	var camera: Camera3D = photo.get_node("Camera")
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.look_at_from_position(_read(options.de), _read(options.vers))
	camera.fov = float(options.champ)
	if options.fenetre:
		_open_window(camera, view, options)
	var middle := camera.unproject_position(ball.position) / Vector2(view.size)
	var side := camera.unproject_position(ball.position + camera.global_basis.x * HomePlaces.BALL_RADIUS_M) / Vector2(view.size)
	print("AFFICHE %f %f %f" % [middle.x, middle.y, absf(side.x - middle.x)])
	Engine.time_scale = 0.0  # the water is the same in every picture
	var ids: Array = [options.seule] if options.seule else Balls.NAMES.keys() + ["vide"]
	for id: String in ids:
		if id == "vide":
			ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		else:
			ball.material_override = Balls.get_look(id)
		for i in FEW_FRAMES:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [options.sortie, id])
	get_tree().quit()


## The same eye through a wider window, in units of the standing picture: the ball keeps every pixel, so its cut-outs serve twice.
func _open_window(camera: Camera3D, view: SubViewport, options: Dictionary) -> void:
	var window: PackedFloat64Array = options.fenetre.split_floats(",")
	var standing := Vector2(int(options.taille.get_slice("x", 0)), int(options.taille.get_slice("x", 1)))
	var unit_m := camera.near * tan(deg_to_rad(camera.fov / 2.0)) / (standing.x / 2.0)
	var from_middle := Vector2(window[0] + window[2] / 2.0, window[1] + window[3] / 2.0) - standing / 2.0
	view.size = Vector2i((Vector2(window[2], window[3]) * float(options.fois)).round())
	camera.set_frustum(window[2] * unit_m, Vector2(from_middle.x, -from_middle.y) * unit_m, camera.near, camera.far)


func _read(text: String) -> Vector3:
	var parts := text.split_floats(",")
	return Vector3(parts[0], parts[1], parts[2])
