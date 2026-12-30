# Joins the three levels of the heaviest plants in one model each: NAME.res. The near one is the model of the game, untouched; the two others come from docs/artiste/modeles/loin.py.
# Godot draws one of the three by itself: all their points are in the same model, and each level is a list of triangles.
# Arguments after "--": the folder of NAME_1.glb and NAME_2.glb, the folder to write to.
extends SceneTree

const PIXELS_M := 1669.0  # on the usual phone, 1 m at 1 m of the camera. The unfolded phone changes level at 0.74 of these distances
## file -> metres from which it is drawn in the middle level, then in the far one
const FROM_M := {"objets/chene": [40, 90], "ile/chene_large": [45, 95], "objets/sapin": [40, 85], "ile/sapin_touffu": [45, 90],
	"objets/buisson": [30, 65], "objets/fleurs": [42, 80], "ile/fougere": [34, 65]}


func _init() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var to: String = OS.get_cmdline_user_args()[1]
	for file: String in FROM_M:
		var near: Mesh = _find_mesh(load("res://art/%s.glb" % file).instantiate())
		var arrays := near.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var box := near.get_aabb()
		var line := "%s : %d" % [file, arrays[Mesh.ARRAY_INDEX].size() / 3]
		var levels := {}
		for i in 2:
			var simpler := _open("%s/%s_%d.glb" % [from, file.get_file(), i + 1])
			var triangles: PackedInt32Array = simpler[Mesh.ARRAY_INDEX]
			for k in triangles.size():
				triangles[k] += points.size()
			for point: Vector3 in simpler[Mesh.ARRAY_VERTEX]:
				points.append(point.clamp(box.position, box.end))  # the same box: the same distances for Godot
			normals.append_array(simpler[Mesh.ARRAY_NORMAL])
			uvs.append_array(simpler[Mesh.ARRAY_TEX_UV])
			levels[FROM_M[file][i] / PIXELS_M] = triangles
			line += ", puis %d dès %d m" % [triangles.size() / 3, FROM_M[file][i]]
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = normals
		all[Mesh.ARRAY_TEX_UV] = uvs
		all[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], levels, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		if not mesh.get_aabb().is_equal_approx(box):
			printerr("À REVOIR : ", file, " change de boîte ", box, mesh.get_aabb())
		var path := "%s/%s.res" % [to, file.get_file()]
		if ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS) != OK:
			printerr("À REVOIR : ", path, " n'est pas écrit")
		print("MODELE ", line, " ; ", FileAccess.get_file_as_bytes(path).size() / 1000, " Ko")
	quit()


func _open(path: String) -> Array:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(path, state)
	return state.meshes[0].mesh.get_surface_arrays(0)


func _find_mesh(model: Node) -> Mesh:
	var mesh: Mesh = model.find_children("*", "MeshInstance3D", true, false)[0].mesh
	model.free()
	return mesh
