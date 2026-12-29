# M064, M067: writes where grass may grow, for vivant.py. Argument after "--": a file. Four lists of float32, each after its length:
# lawn: triangles of the lawn; gash: points of the gashes; road: [x, z, right x, right z, half width, y, road, metres along it] every half metre;
# foot: [x, y, z of the foot of a wall inside the path, x and z of the way in, x and z of the way on, slope, matter, road, metres along it], where a tuft may stand.
extends SceneTree

const MATTERS := ["herbe", "bois", "granit", "plastique"]
const BEFORE_HOLE_M := 9.0  # no tuft so near a hole or an edge without a wall that comes: both are seen as before
const AFTER_HOLE_M := 2.5


func _init() -> void:
	var level := Level.open("res://niveaux/tutoriel.json")
	var lawn := PackedFloat32Array()
	var gash := PackedFloat32Array()
	var land: Node3D = load("res://art/ile/terrain.scn").instantiate()
	for part: MeshInstance3D in land.get_children():
		if part.name in ["Lac", "Mer"]:
			continue
		var arrays := part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(points.size()))
		for i in range(0, order.size(), 3):
			var kind := kinds[order[i]].y
			for j in 3:
				var at := part.position + points[order[i + j]]
				if kind < 0.5:
					lawn.append_array([at.x, at.y, at.z])
				elif kind > 2.5 and kind < 3.5:
					gash.append_array([at.x, at.z])
	var road := PackedFloat32Array()
	var foot := PackedFloat32Array()
	for number in level.roads.size():
		var one := level.roads[number]
		var open := _find_open(one)
		for i in one.slices.size():
			var slice := one.slices[i]
			if not slice.has_floor:
				continue
			road.append_array([slice.place.x, slice.place.z, slice.right.x, slice.right.z, slice.half_m, slice.place.y, number, slice.at_m])
			if i == one.slices.size() - 1 or open.any(func(at_m: float) -> bool: return at_m > slice.at_m - AFTER_HOLE_M and at_m < slice.at_m + BEFORE_HOLE_M):
				continue
			for side: float in [-1.0, 1.0]:
				if slice.point["gauche" if side < 0.0 else "droite"] == "mur" and not level._is_on_other_floor(one, i, side, true):
					var at := slice.get_corner(side)
					foot.append_array([at.x, at.y, at.z, -side * slice.right.x, -side * slice.right.z, slice.way.x, slice.way.z, slice.slope, MATTERS.find(slice.matter), number, slice.at_m])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for list: PackedFloat32Array in [lawn, gash, road, foot]:
		file.store_32(list.size())
		file.store_buffer(list.to_byte_array())
	print("TERRAIN %d triangles de pelouse, %d tranches de chemin, %d pieds de mur" % [lawn.size() / 9, road.size() / 8, foot.size() / 11])
	land.free()
	level.free()
	quit(0)


## Where there is no floor, or no wall on one side.
func _find_open(road: LevelRoad) -> Array:
	var found: Array = []
	for slice in road.slices:
		if not slice.has_floor or slice.point["gauche"] != "mur" or slice.point["droite"] != "mur":
			found.append(slice.at_m)
	return found
