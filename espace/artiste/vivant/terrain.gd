# M064: writes where grass may grow, for herbe.py. Argument after "--": a file.
# {lawn: triangles of the lawn, gash: points of the gashes, road: [x, z, right x, right z, half width, y] every half metre}
extends SceneTree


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
	for one in level.roads:
		for slice in one.slices:
			if slice.has_floor:
				road.append_array([slice.place.x, slice.place.z, slice.right.x, slice.right.z, slice.half_m, slice.place.y])
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for list: PackedFloat32Array in [lawn, gash, road]:
		file.store_32(list.size())
		file.store_buffer(list.to_byte_array())
	print("TERRAIN %d triangles de pelouse, %d tranches de chemin" % [lawn.size() / 9, road.size() / 6])
	land.free()
	level.free()
	quit(0)
