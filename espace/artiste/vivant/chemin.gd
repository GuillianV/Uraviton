# The picture of the path is cut every half metre, even where it is straight and flat: 31 174 triangles, drawn whole from anywhere.
# This one joins the panels that go on in the same plane: the same picture, a few thousand triangles. The contacts are elsewhere and do not change.
# M072: on earth and sand, UV = metres from the grass before and from the grass after (FAR_M: no grass there), UV2.x = metres across. The ground draws the uneven end of the grass with them.
# Argument after "--": the file to write (.res).
extends SceneTree

const SAME_M := 0.002
const LOOSE := ["bois", "plastique"]  # what the grass runs over, where they meet
const FAR_M := 1000.0
const SQUARE_M := 2.0
const SEAM_M := Vector2(0.02, 0.003)  # half its width, and how far above the stone

var _corners := {}  # square of SQUARE_M -> the corners of all the panels there


func _init() -> void:
	var level := Level.open("res://niveaux/tutoriel.json")
	var old: Mesh = level.find_child("Chemin", true, false).find_child("Dessin", true, false).mesh
	var mesh := ArrayMesh.new()
	var surfaces: Array = []
	for surface in old.get_surface_count():
		var arrays := old.surface_get_arrays(surface)
		var matter: String = old.surface_get_material(surface).resource_path.get_file().get_basename()
		var pieces := _find_pieces(level, matter) if matter in LOOSE else []
		surfaces.append([surface, matter, pieces, _join(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL])])
	_read_corners(surfaces)
	for one: Array in surfaces:
		var surface: int = one[0]
		var matter: String = one[1]
		var pieces: Array = one[2]
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for joined: Array in one[3]:
			var panel := _close(joined)
			var piece: Array = _get_nearest(pieces, panel[0]) if pieces else []
			for i in panel[0].size():
				if piece:
					var from: Vector3 = panel[0][i] - piece[0]
					var along := from.dot(piece[1])
					tool.set_uv(Vector2(along if piece[3] else FAR_M, piece[2] - along if piece[4] else FAR_M))
					tool.set_uv2(Vector2(from.dot(piece[1].cross(Vector3.UP)), 0.0))
				tool.set_normal(panel[1][i])
				tool.add_vertex(panel[0][i])
		if matter == "quartz":
			for point in _read_seams(level):
				tool.set_normal(Vector3.UP)
				tool.add_vertex(point)
		tool.index()
		tool.commit(mesh)
		mesh.surface_set_name(surface, matter)
	var counts := [0, 0]
	for surface in mesh.get_surface_count():
		counts[0] += old.surface_get_array_len(surface) / 3
		counts[1] += mesh.surface_get_array_index_len(surface) / 3
	var error := ResourceSaver.save(mesh, OS.get_cmdline_user_args()[0], ResourceSaver.FLAG_COMPRESS)
	print("CHEMIN %d triangles, %d avant%s" % [counts[1], counts[0], "" if error == OK else ", PAS ÉCRIT"])
	level.free()
	quit(error)


## M084: a stone block stands right against the wall, just as high, and the dark side of the wall showed through in dots. A thin strip of the same stone lies on the seam, two triangles for each block.
func _read_seams(level: Level) -> PackedVector3Array:
	var points := PackedVector3Array()
	for picture: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		var box := picture.mesh as BoxMesh
		if not box or not box.material.resource_path.ends_with("quartz.tres"):
			continue
		var at: Transform3D = picture.get_parent().transform * picture.transform
		var near := Vector3.INF
		for slice in level.roads[0].slices:
			if slice.place.distance_to(at.origin) < near.distance_to(at.origin):
				near = slice.place
		var side := -signf((at.affine_inverse() * near).x)  # away from the middle of the path
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(at * Vector3(side * box.size.x / 2.0 + corner.x * SEAM_M.x, box.size.y / 2.0 + SEAM_M.y, corner.y * box.size.z / 2.0))
	return points


## Where the path is of this matter: [first place, way, metres, grass before, grass after]. Such pieces are all straight.
func _find_pieces(level: Level, matter: String) -> Array:
	var pieces: Array = []
	for road in level.roads:
		var first := -1
		for i in road.slices.size():
			var is_in := road.slices[i].has_floor and road.slices[i].matter == matter
			if is_in and first < 0:
				first = i
			elif not is_in and first >= 0:
				var from := road.slices[first]
				var to := road.slices[i]
				if from.way.distance_to(road.slices[i - 1].way) > 0.01:
					push_error("un sol de %s tourne : le bord de l'herbe y serait faux" % matter)
				pieces.append([from.place, from.way, (to.place - from.place).dot(from.way), first > 0 and _is_grass(road.slices[first - 1]), _is_grass(to)])
				first = -1
	return pieces


func _is_grass(slice: LevelRoad.Slice) -> bool:
	return slice.has_floor and slice.matter == "herbe"


func _get_nearest(pieces: Array, points: PackedVector3Array) -> Array:
	var middle := (points[0] + points[1] + points[2]) / 3.0
	var best: Array = pieces[0]
	for piece: Array in pieces:
		if _get_gap(piece, middle) < _get_gap(best, middle):
			best = piece
	return best


func _get_gap(piece: Array, at: Vector3) -> float:
	var from: Vector3 = piece[0]
	var end: Vector3 = from + piece[1] * piece[2]
	return Geometry3D.get_closest_point_to_segment(Vector3(at.x, from.y, at.z), from, end).distance_to(Vector3(at.x, from.y, at.z))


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


## M084: a corner of one panel in the middle of the side of another leaves a dotted dark line between them. These sides take the corner too.
func _read_corners(surfaces: Array) -> void:
	for one: Array in surfaces:
		for panel: Array in one[3]:
			for point: Vector3 in panel[0]:
				var key := Vector3i((point / SQUARE_M).floor())
				if key not in _corners:
					_corners[key] = {}
				_corners[key][(point * 1000.0).round()] = point


func _close(panel: Array) -> Array:
	var turns: Array = []  # the corners, in the order of the triangles
	if panel.size() > 2:
		var c: Array = panel[2]
		turns = [c[0], c[1], c[2], c[3]] if panel[0][1] == c[1] else [c[0], c[3], c[2], c[1]]
	else:
		turns = Array(panel[0])
	var ring := PackedVector3Array()
	for i in turns.size():
		ring.append(turns[i])
		ring.append_array(_find_between(turns[i], turns[(i + 1) % turns.size()]))
	if ring.size() == turns.size():
		return panel
	var middle := Vector3.ZERO
	var tilt := Vector3.ZERO
	for point: Vector3 in turns:
		middle += point / turns.size()
	for normal: Vector3 in panel[1]:
		tilt += normal
	var is_flat: bool = panel[1][0].distance_to(tilt.normalized()) < 0.001
	if not is_flat:
		return panel
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in ring.size():
		points.append_array([middle, ring[i], ring[(i + 1) % ring.size()]])
		normals.append_array([panel[1][0], panel[1][0], panel[1][0]])
	return [points, normals]


func _find_between(from: Vector3, to: Vector3) -> Array:
	var found := {}
	var low := Vector3i((from.min(to) / SQUARE_M - Vector3.ONE * 0.01).floor())
	var high := Vector3i((from.max(to) / SQUARE_M + Vector3.ONE * 0.01).floor())
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			for z in range(low.z, high.z + 1):
				for point: Vector3 in _corners.get(Vector3i(x, y, z), {}).values():
					var gap := minf(point.distance_to(from), point.distance_to(to))
					if gap > SAME_M * 2.0 and _is_on_line(from, point, to):
						found[(point * 200.0).round()] = point
	var between := found.values()
	between.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
	return between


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
