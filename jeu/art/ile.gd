# The island around the tutorial, in the coordinates of its level. Only pictures: nothing here touches the ball. Not in the game yet.
# One passage is dressed, as an example: the bank before the first turn, which is also the one across the edge of the void.
# Heights come from the ground: python espace/artiste/ile.py sol prints this list again with the right ones.
extends Node3D

## Name of the file, place of its foot, degrees around y, size.
const THINGS := [
	["ile/chene_large", Vector3(-13.5, -0.28, -24.0), 0.0, 1.0],
	["ile/sapin_touffu", Vector3(-12.0, 0.02, -34.0), 0.0, 0.85],
	["ile/sapin_touffu", Vector3(-18.0, 0.30, -31.0), 130.0, 1.05],
	["ile/sapin_touffu", Vector3(-11.5, -0.48, -12.5), 250.0, 0.9],
	["ile/ruine_mur", Vector3(-9.0, -0.20, -31.0), 60.0, 1.0],
	["ile/ruine_colonne", Vector3(-2.6, -0.47, -32.4), 0.0, 0.9],
	["ile/rocher_mousse", Vector3(15.0, -0.43, -33.6), 200.0, 0.9],
	["ile/rocher_mousse", Vector3(-8.6, -0.44, -16.5), 40.0, 0.7],
	["ile/souche_creuse", Vector3(-8.8, -0.45, -20.0), 30.0, 0.9],
	["ile/tronc_couche", Vector3(-9.2, -0.44, -27.0), 70.0, 0.8],
	["ile/fougere", Vector3(-10.6, -0.48, -21.6), 0.0, 1.4],
	["ile/fougere", Vector3(-9.6, -0.44, -24.4), 100.0, 1.2],
	["ile/fougere", Vector3(-14.6, -0.18, -34.6), 200.0, 1.4],
	["ile/herbes_hautes", Vector3(-6.6, -0.24, -34.2), 0.0, 1.0],
	["ile/herbes_hautes", Vector3(0.9, -0.43, -32.3), 80.0, 0.9],
	["ile/herbes_hautes", Vector3(12.6, -0.46, -34.6), 160.0, 0.9],
	["ile/herbes_hautes", Vector3(-8.0, -0.41, -13.6), 240.0, 1.0],
	["objets/cloture", Vector3(10.4, -0.40, -32.7), 180.0, 1.1],
	["objets/cloture", Vector3(6.9, -0.40, -32.7), 180.0, 1.1],
	["objets/fleurs", Vector3(3.6, -0.41, -32.2), 180.0, 1.3],
]

## The danger signs of the published decor, unchanged: a broken fence on each side of the three holes, on its own rock in the ravine.
## Middle of the top, half its size along x and z, degrees around y. Then the fence: place, degrees, size.
const ROCKS := [
	[Vector3(-12.3, 0.55, -106.0), Vector2(2.5, 1.5), 0.0, Vector3(-12.0, 0.55, -106.0), 0.0, 1.0],
	[Vector3(2.3, 0.55, -106.0), Vector2(2.5, 1.5), 0.0, Vector3(2.0, 0.55, -106.0), 180.0, 1.0],
	[Vector3(-2.7, 0.45, -140.6), Vector2(2.4, 1.3), -19.9, Vector3(-2.65, 0.45, -140.59), -19.9, 1.1],
	[Vector3(8.9, 0.45, -136.4), Vector2(2.4, 1.3), -19.9, Vector3(8.90, 0.45, -136.41), 160.1, 1.1],
	[Vector3(6.4, 2.5, -233.5), Vector2(3.3, 1.6), 0.0, Vector3(7.0, 2.5, -233.5), 0.0, 1.2],
	[Vector3(22.6, 2.5, -233.5), Vector2(3.3, 1.6), 0.0, Vector3(22.0, 2.5, -233.5), 180.0, 1.2],
]


func _ready() -> void:
	var places := {}  # name -> where it stands: one drawing for all that look the same
	for thing: Array in THINGS:
		if thing[0] not in places:
			places[thing[0]] = []
		places[thing[0]].append(get_place(thing))
	for file: String in places:
		_add_all(file, places[file])
	for rock: Array in ROCKS:
		_add_rock(rock)


static func get_place(thing: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(thing[2])).scaled(Vector3.ONE * thing[3]), thing[1])


func _add_all(file: String, places: Array) -> void:
	var model: Node3D = load("res://art/%s.glb" % file).instantiate()
	var part: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = part.mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var look := MultiMeshInstance3D.new()
	look.name = file.get_file()
	look.multimesh = many
	add_child(look)
	model.free()


func _add_rock(rock: Array) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 1.0
	cone.bottom_radius = 0.35
	cone.height = 1.0 + 0.6 * rock[1].length()
	cone.radial_segments = 20
	cone.rings = 1
	cone.material = preload("res://art/matieres/ilot.tres")
	var look := MeshInstance3D.new()
	look.name = "Rocher"
	look.mesh = cone
	look.position = rock[0] + Vector3.DOWN * cone.height / 2.0
	look.rotation_degrees.y = rock[2]
	look.scale = Vector3(rock[1].x, 1.0, rock[1].y)
	add_child(look, true)
	var fence: Node3D = preload("res://art/objets/cloture_cassee.glb").instantiate()
	fence.transform = get_place(["", rock[3], rock[4], rock[5]])
	add_child(fence)
