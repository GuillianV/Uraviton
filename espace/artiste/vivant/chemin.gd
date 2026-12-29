# The picture of the path is cut every half metre, even where it is straight and flat: 31 174 triangles, drawn whole from anywhere.
# This one joins the panels that go on in the same plane: the same picture, a few thousand triangles. The contacts are elsewhere and do not change.
# Argument after "--": the file to write (.res).
extends SceneTree

const SAME_M := 0.002


func _init() -> void:
	var level := Level.open("res://niveaux/tutoriel.json")
	var old: Mesh = level.find_child("Chemin", true, false).find_child("Dessin", true, false).mesh
	var mesh := ArrayMesh.new()
	for surface in old.get_surface_count():
		var arrays := old.surface_get_arrays(surface)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for panel: Array in _join(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL]):
			for i in panel[0].size():
				tool.set_normal(panel[1][i])
				tool.add_vertex(panel[0][i])
		tool.index()
		tool.commit(mesh)
		mesh.surface_set_name(surface, old.surface_get_material(surface).resource_path.get_file().get_basename())
	var counts := [0, 0]
	for surface in mesh.get_surface_count():
		counts[0] += old.surface_get_array_len(surface) / 3
		counts[1] += mesh.surface_get_array_index_len(surface) / 3
	var error := ResourceSaver.save(mesh, OS.get_cmdline_user_args()[0], ResourceSaver.FLAG_COMPRESS)
	print("CHEMIN %d triangles, %d avant%s" % [counts[1], counts[0], "" if error == OK else ", PAS ÉCRIT"])
	level.free()
	quit(error)


## Two triangles that share a side, as Level writes them: [c0, c1, c2] and [c0, c2, c3], each perhaps turned over. c0 to c1 goes along the path.
func _join(points: PackedVector3Array, normals: PackedVector3Array) -> Array:
	var done: Array = []  # [points, normals], in triangles
	var open := {}  # the end of a panel -> its number in done
	var i := 0
	while i < points.size():
		var turned := i + 5 < points.size() and points[i] == points[i + 3] and points[i + 1] == points[i + 5]
		var straight := i + 5 < points.size() and points[i] == points[i + 3] and points[i + 2] == points[i + 4]
		var is_flat := turned or straight
		if is_flat:
			for k in range(1, 6):
				is_flat = is_flat and normals[i].distance_to(normals[i + k]) < 0.0005
		if not is_flat:
			done.append([points.slice(i, i + 3), normals.slice(i, i + 3)])
			i += 3
			continue
		var c := [points[i], points[i + 2], points[i + 1], points[i + 4]] if turned else [points[i], points[i + 1], points[i + 2], points[i + 5]]
		var normal := normals[i]
		var start := _get_key(c[0], c[3], normal)
		if start in open:
			var before: Array = done[open[start]]
			var b: Array = before[2]
			if _is_on_line(b[0], b[1], c[1]) and _is_on_line(b[3], b[2], c[2]):
				var place: int = open[start]
				open.erase(start)
				done[place] = _make_panel([b[0], c[1], c[2], b[3]], normal, turned)
				open[_get_key(c[1], c[2], normal)] = place
				i += 6
				continue
		open[_get_key(c[1], c[2], normal)] = done.size()
		done.append(_make_panel(c, normal, turned))
		i += 6
	return done


func _make_panel(c: Array, normal: Vector3, turned: bool) -> Array:
	var points := PackedVector3Array([c[0], c[2], c[1], c[0], c[3], c[2]] if turned else [c[0], c[1], c[2], c[0], c[2], c[3]])
	var normals := PackedVector3Array()
	normals.resize(6)
	normals.fill(normal)
	return [points, normals, c]


func _get_key(one: Vector3, other: Vector3, normal: Vector3) -> Array:
	return [(one * 500.0).round(), (other * 500.0).round(), (normal * 200.0).round()]


func _is_on_line(from: Vector3, middle: Vector3, to: Vector3) -> bool:
	return Geometry3D.get_closest_point_to_segment(middle, from, to).distance_to(middle) < SAME_M
