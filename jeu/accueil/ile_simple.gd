# The home island in plain shapes, until the artist gives art/accueil/ile_accueil.tscn. Built from the same places.
extends Node3D

const GRASS := Color("6cc148")
const ROAD := Color("92e566")
const EARTH := Color("8a5639")
const SAND := Color("f0dfb4")
const STONE := Color("f3efe4")
const WOOD := Color("a9694a")
const LEAVES := Color("3f9f57")
const ROOF := Color("2b78bf")
const FEAT := Color("f2b71f")
const RING := Color("d9ab78")
const SEA := Color("2b7fc0")
const MAST := preload("res://art/arrivee.tscn")
const ISLET_HALF := Vector2(2.2, 1.8)
const SEA_M := 600.0

var _shapes: Node3D

@onready var _places: HomePlaces = $Reperes


func set_stage(stage: int) -> void:
	_places.set_stage(stage)
	if _shapes:
		_shapes.free()
	_shapes = Node3D.new()
	add_child(_shapes)
	var at := HomePlaces.STAGES[stage]
	_add(BoxMesh.new(), Vector3(0.0, -0.5, -200.0), Vector3(SEA_M, 1.0, SEA_M), SEA)
	_add_land(Vector3(at.middle.x, HomePlaces.GROUND_M, at.middle.y), at.half)
	_add_land(_places.get_marker("ilot").position, ISLET_HALF)
	_add_disc($Reperes/Boule.position, 1.5, RING)
	_add_road(at.north_m, at.ilot.y + 1.75)
	var mast := MAST.instantiate()
	mast.transform = ($Reperes/Ilot1.transform * $Reperes/Ilot1/Mat.transform).scaled_local(Vector3.ONE * HomePlaces.MAST_SIZE)
	_shapes.add_child(mast)
	var workshop: Transform3D = $Reperes/Atelier.transform
	var tree: Vector3 = $Reperes/Arbre.position
	if stage == 0:
		for i in 6:
			_add(BoxMesh.new(), workshop * Vector3(0.0, 0.08 + 0.14 * (i / 2), -0.2 + 0.4 * (i % 2)), Vector3(2.0, 0.12, 0.34), WOOD, workshop.basis)
		_add_disc(tree, 0.85, EARTH)
		_add_tree(tree, 0.09, 1.0, 0.45)
	else:
		_add_workshop(workshop)
		_add_tree(tree, 0.25, 2.2, 1.3)


## One yellow ball in the tree for each feat.
func show_feats(count: int) -> void:
	var tree: Vector3 = $Reperes/Arbre.position
	for i in count:
		var side := Vector3.BACK.rotated(Vector3.RIGHT, -0.5 + 0.5 * (i % 3)).rotated(Vector3.UP, -0.7 + 0.35 * i)
		_add(SphereMesh.new(), tree + Vector3.UP * 3.0 + side * 1.35, Vector3.ONE * 0.5, FEAT)


func _add_land(middle: Vector3, half: Vector2) -> void:
	for ring: Array in [[0.0, middle.y, GRASS], [0.25, 0.8, EARTH], [1.0, 0.12, SAND]]:
		var disc := CylinderMesh.new()
		disc.radial_segments = 48
		disc.top_radius = 1.0
		disc.bottom_radius = 1.0
		_add(disc, Vector3(middle.x, ring[1] / 2.0, middle.z), Vector3(half.x + ring[0], ring[1] / 2.0, half.y + ring[0]), ring[2])


func _add_disc(place: Vector3, radius_m: float, colour: Color) -> void:
	_add(CylinderMesh.new(), place + Vector3.UP * 0.02, Vector3(radius_m * 2.0, 0.02, radius_m * 2.0), colour)


## Flat pieces, and stones on both sides.
func _add_road(north_m: float, bridge_end: float) -> void:
	var road := _places.road
	var length_m := road.get_baked_length()
	var at_m := 1.4
	while at_m < length_m:
		var frame := road.sample_baked_with_rotation(at_m, false)
		var is_bridge := frame.origin.z < north_m + 0.25 and frame.origin.z > bridge_end
		var width_m := HomePlaces.BRIDGE_WIDTH_M if frame.origin.z < north_m + 0.25 else HomePlaces.ROAD_WIDTH_M
		_add(BoxMesh.new(), frame * Vector3(0.0, -0.1 if is_bridge else -0.07, 0.0), Vector3(width_m, 0.2, 0.55), STONE.darkened(0.15) if is_bridge else ROAD, frame.basis)
		for side: float in [-1.0, 1.0]:
			_add(BoxMesh.new(), frame * Vector3(side * width_m / 2.0, 0.08, 0.0), Vector3(0.22, 0.26, 0.42), STONE, frame.basis)
		at_m += 0.5


func _add_workshop(at: Transform3D) -> void:
	_add(BoxMesh.new(), at * Vector3(0.0, 0.06, 0.45), Vector3(3.7, 0.22, 3.5), STONE.darkened(0.1), at.basis)
	for x: float in [-1.6, 1.6]:
		_add(BoxMesh.new(), at * Vector3(x, 1.4, 0.05), Vector3(0.24, 2.7, 0.24), WOOD, at.basis)
	_add(BoxMesh.new(), at * Vector3(0.0, 1.1, -1.18), Vector3(3.4, 2.0, 0.1), WOOD, at.basis)
	_add(BoxMesh.new(), at * Vector3(0.0, 2.65, -0.45), Vector3(4.2, 0.12, 1.9), ROOF, at.basis * Basis(Vector3.RIGHT, 0.4))
	_add(CylinderMesh.new(), at * Vector3(0.0, 0.42, 1.3), Vector3(1.4, 0.3, 1.4), STONE, at.basis)


func _add_tree(foot: Vector3, trunk_m: float, height_m: float, leaves_m: float) -> void:
	_add(CylinderMesh.new(), foot + Vector3.UP * height_m / 2.0, Vector3(trunk_m * 2.0, height_m / 2.0, trunk_m * 2.0), WOOD)
	_add(SphereMesh.new(), foot + Vector3.UP * (height_m + leaves_m * 0.6), Vector3.ONE * leaves_m * 2.0, LEAVES)


func _add(mesh: PrimitiveMesh, place: Vector3, size: Vector3, colour: Color, turned := Basis.IDENTITY) -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	mesh.material = paint
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	shape.transform = Transform3D(turned.scaled_local(size), place)
	_shapes.add_child(shape)
