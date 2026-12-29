# What stands around the path of the tutorial, in the coordinates of its level (x to the right at the start, -z ahead). Nothing here touches the ball.
# Three signs, always the same: a whole fence where the path turns, a fence across the way, broken where one jumps, at the edge of a hole, flowers on the way to go.
extends Node3D

const GROUND: Material = preload("res://art/matieres/ilot.tres")
const FOOT_PART := 0.35  # width of the bottom of an islet, for a top of 1

## Pieces of lawn on a cone of earth: middle of the top, then half its size along x and z, then degrees around y.
const ISLETS := [
	# Pocket: behind the wall at its end, then the trees, far enough for the camera to pass before them
	[Vector3(19.5, -0.6, -109.2), Vector2(9.5, 2.4), 0.0],
	[Vector3(26.0, -0.8, -117.5), Vector2(6.5, 3.4), 0.0],
	# After the gate: beyond the open edge
	[Vector3(10.0, -0.8, -38.6), Vector2(7.5, 2.6), 0.0],
	# Small hole: at its edge, on both sides, and nothing after it: the dark shows
	[Vector3(-12.3, 0.55, -106.0), Vector2(2.5, 1.5), 0.0],
	[Vector3(2.3, 0.55, -106.0), Vector2(2.5, 1.5), 0.0],
	# Choice: along the safe way, then behind its first bend
	[Vector3(-12.3, -0.3, -125.5), Vector2(1.9, 5.0), 0.0],
	[Vector3(-5.6, -0.2, -145.4), Vector2(6.0, 2.3), -48.0],
	# Yellow hole: at its edge, on both sides, along its slanted way
	[Vector3(-2.7, 0.45, -140.6), Vector2(2.4, 1.3), -19.9],
	[Vector3(8.9, 0.45, -136.4), Vector2(2.4, 1.3), -19.9],
	# Big hole: at its edge, on both sides
	[Vector3(6.4, 2.5, -233.5), Vector2(3.3, 1.6), 0.0],
	[Vector3(22.6, 2.5, -233.5), Vector2(3.3, 1.6), 0.0],
]

## Name of the file in res://art/objets, place of its foot, degrees around y, size.
const THINGS := [
	["cloture", Vector3(25.6, -0.6, -108.4), 0.0, 1.0],
	["cloture", Vector3(22.4, -0.6, -108.4), 0.0, 1.0],
	["cloture", Vector3(19.2, -0.6, -108.4), 0.0, 1.0],
	["fleurs", Vector3(15.8, -0.6, -108.6), 0.0, 1.3],
	["fleurs", Vector3(13.2, -0.6, -108.9), 40.0, 1.2],
	["sapin", Vector3(29.6, -0.8, -117.2), 0.0, 1.1],
	["chene", Vector3(25.0, -0.8, -118.0), 60.0, 1.1],
	["buisson", Vector3(22.7, -0.8, -117.4), 10.0, 1.0],

	["rocher", Vector3(14.6, -0.8, -38.8), 200.0, 0.9],
	["cloture", Vector3(11.4, -0.8, -39.6), 180.0, 1.1],
	["cloture", Vector3(7.9, -0.8, -39.6), 180.0, 1.1],
	["fleurs", Vector3(4.6, -0.8, -39.4), 180.0, 1.3],

	["cloture_cassee", Vector3(-12.0, 0.55, -106.0), 0.0, 1.0],
	["cloture_cassee", Vector3(2.0, 0.55, -106.0), 180.0, 1.0],

	["fleurs", Vector3(-11.8, -0.3, -122.6), 80.0, 1.4],
	["fleurs", Vector3(-11.9, -0.3, -125.6), 100.0, 1.4],
	["fleurs", Vector3(-11.8, -0.3, -128.6), 80.0, 1.4],
	["souche", Vector3(-2.7, -0.2, -142.3), 0.0, 0.7],
	["cloture", Vector3(-4.9, -0.2, -143.7), -48.0, 1.2],
	["cloture", Vector3(-7.45, -0.2, -146.55), -48.0, 1.2],
	["fleurs", Vector3(-9.0, -0.2, -148.9), -48.0, 1.3],

	["cloture_cassee", Vector3(-2.65, 0.45, -140.59), -19.9, 1.1],
	["cloture_cassee", Vector3(8.90, 0.45, -136.41), 160.1, 1.1],

	["cloture_cassee", Vector3(7.0, 2.5, -233.5), 0.0, 1.2],
	["cloture_cassee", Vector3(22.0, 2.5, -233.5), 180.0, 1.2],
]


func _ready() -> void:
	for islet: Array in ISLETS:
		_add_islet(islet[0], islet[1], islet[2])
	for thing: Array in THINGS:
		var node: Node3D = load("res://art/objets/%s.glb" % thing[0]).instantiate()
		node.position = thing[1]
		node.rotation_degrees.y = thing[2]
		node.scale = Vector3.ONE * thing[3]
		add_child(node)


func _add_islet(top: Vector3, half: Vector2, degrees: float) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 1.0
	cone.bottom_radius = FOOT_PART
	cone.height = 1.0 + 0.6 * half.length()
	cone.radial_segments = 20
	cone.rings = 1
	cone.material = GROUND
	var look := MeshInstance3D.new()
	look.mesh = cone
	look.position = top + Vector3.DOWN * cone.height / 2.0
	look.rotation_degrees.y = degrees
	look.scale = Vector3(half.x, 1.0, half.y)
	add_child(look)
