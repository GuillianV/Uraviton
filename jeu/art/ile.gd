# The island around the tutorial, in the coordinates of its level. Only pictures: nothing here touches the ball. Not in the game yet.
# What stands on it is in ile/decor.json, written by docs/artiste/modeles/ile_decor.gd from the path of the level: change it there.
extends Node3D

const PLACES := "res://art/ile/decor.json"
const PIECE_M := 48.0  # what is not seen is not drawn, one piece of the island at a time
const LOW := ["ile/herbes_hautes", "ile/fougere"]  # no shadow, and nothing at all far away
const LOW_SEEN_M := 45.0
const DETAIL := 0.3  # under 1: simpler shapes sooner with the distance, to stay under 110 000 triangles for each picture


func _ready() -> void:
	var places: Dictionary = read()
	var groups := {}  # [file, piece] -> where: one drawing for all that look the same there
	for thing: Array in places.objets:
		_add_to(groups, thing)
	for rock: Array in places.rochers:
		_add_rock(rock)
		for thing: Array in rock[3]:
			_add_to(groups, thing)
	for key: Array in groups:
		_add_all(key[0], groups[key])


## {objets: [[file, [x, y, z], degrees around y, size]], rochers: [[middle of the top, half its size, degrees, things on it]]}
static func read() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PLACES))


static func get_place(thing: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(thing[2])).scaled(Vector3.ONE * thing[3]), Vector3(thing[1][0], thing[1][1], thing[1][2]))


func _add_to(groups: Dictionary, thing: Array) -> void:
	var key := [thing[0], floori(thing[1][2] / PIECE_M)]
	if key not in groups:
		groups[key] = []
	groups[key].append(get_place(thing))


func _add_all(file: String, places: Array) -> void:
	var model: Node3D = load("res://art/%s.glb" % file).instantiate()
	var part: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	# Places are told from the middle of the group: the distance to the camera, and so the detail drawn, is measured from there.
	var middle := Vector3.ZERO
	for place: Transform3D in places:
		middle += place.origin / places.size()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = part.mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i].translated(-middle))
	var look := MultiMeshInstance3D.new()
	look.name = file.get_file()
	look.multimesh = many
	look.position = middle
	look.lod_bias = DETAIL
	if file in LOW:
		look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		look.visibility_range_end = LOW_SEEN_M
	add_child(look, true)
	model.free()


func _add_rock(rock: Array) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 1.0
	cone.bottom_radius = 0.35
	cone.height = 1.0 + 0.6 * Vector2(rock[1][0], rock[1][1]).length()
	cone.radial_segments = 20
	cone.rings = 1
	cone.material = preload("res://art/matieres/ilot.tres")
	var look := MeshInstance3D.new()
	look.name = "Rocher"
	look.mesh = cone
	look.position = Vector3(rock[0][0], rock[0][1] - cone.height / 2.0, rock[0][2])
	look.rotation_degrees.y = rock[2]
	look.scale = Vector3(rock[1][0], 1.0, rock[1][1])
	add_child(look, true)
