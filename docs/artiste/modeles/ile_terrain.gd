# Makes the ground of the island around the tutorial: lawns, ravines along the path, and the ridge of earth that carries the path.
# Reads the level, never changes it. Writes res://art/ile/terrain.scn, prints its size. python espace/artiste/ile.py measures how far it is from the ball.
# From the root: godot --headless --path jeu --script "$PWD/docs/artiste/modeles/ile_terrain.gd"
extends SceneTree

const LEVEL := "res://niveaux/tutoriel.json"
const TARGET := "res://art/ile/terrain.scn"
const CELL_M := 3.0
const CHUNK_M := 48.0  # pieces along the path: the phone skips those that are not seen
const REACH_M := 21.0  # of land around the path
const HUG_M := -1.5  # width of a ravine that is none: the lawn passes under the edge of the slab
const HUG_DOWN_M := 0.35  # the lawn is that much under the floor there
const LAWN_DOWN_M := 0.6
const HILL_M := 1.7
const ROAD_PART := 0.5  # the land follows half of the height of the path
const SQUARE_M := 12.0
const FAR_M := 45.0  # a slice farther than this changes nothing
const RIDGE_STEP := 6  # slices
const RIDGE_IN_M := 0.8
const ROWS: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.25, 1.3), Vector2(-0.1, 3.5)]  # a cliff: metres out, metres down
const RIDGE_ROWS: Array[Vector2] = [Vector2(0.0, 0.9), Vector2(-0.15, 2.2), Vector2(-0.4, 3.6)]
## Width of the ravine beside the path: [road, from this distance, left, right]. HUG_M: the path lies on the lawn (walls on both sides, no jump before).
const WIDTHS: Array[Array] = [
	[0, 0.0, HUG_M, HUG_M], [0, 78.0, 5.0, 5.0], [0, 124.0, 5.0, HUG_M], [0, 152.0, 5.0, 5.0], [0, 180.0, 11.0, 11.0],
	[0, 211.0, 11.0, 11.0], [0, 238.0, 9.0, 9.0], [0, 247.0, 13.0, 13.0], [0, 263.0, 7.0, 7.0], [0, 270.0, HUG_M, 6.0],
	[0, 346.0, 6.0, 6.0], [0, 400.0, 9.0, 9.0], [0, 408.0, 13.0, 13.0], [0, 424.0, 6.5, 6.5],
	[1, 0.0, 6.0, 6.0], [1, 14.0, 12.0, 12.0], [1, 37.0, 6.0, 6.0]]
## More void, as round holes in the land: [road, name of a point, side (-1 left), metres from the middle of the path, radius].
## Outside the edge of the void: nothing behind it but the dark, as far as the camera sees from there.
const VOIDS: Array[Array] = [
	[0, "bord du vide 2", -1.0, 20.0, 15.5], [0, "bord du vide 2", -1.0, 42.0, 19.0],
	[0, "virage droite", -1.0, 19.0, 19.0], [0, "relais quai", -1.0, 27.0, 17.0]]
## The lake: round pools that melt into one, before the outside of a turn: [metres ahead of the corner, metres to the right, radius], seen by a ball that arrives.
const LAKE_AT: Array = [0, "detour 2"]
const LAKE: Array[Vector3] = [Vector3(14.5, -4.0, 7.5), Vector3(9.0, -15.0, 6.5)]
const LAKE_MELT_M := 9.0
const LAKE_LAND_M := 7.0  # of land around it, at least
const LAKE_SIDES := 44
const BANK_M := 0.8
const BANK_UP_M := 0.3
## No ridge under these: the holes and the plank must stay dark.
const BARE: Array[Array] = [[0, 0.0, 76.0], [0, 166.0, 174.0], [0, 221.0, 233.0], [0, 249.0, 260.0], [0, 411.0, 423.0], [1, 18.0, 37.0]]

var _level: Level
var _slices: Array[Dictionary] = []
var _near := {}  # square of the ground -> the slices that count there
var _noise := FastNoiseLite.new()
var _voids: Array[Vector3] = []  # x, z, radius
var _pools: Array[Vector3] = []  # x, z, radius
var _lake_y := 0.0
var _chunks := {}  # number -> {ground: SurfaceTool, cliff: SurfaceTool}


func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 0.045
	_noise.fractal_octaves = 2
	_level = Level.open(LEVEL)
	for r in _level.roads.size():
		for i in range(0, _level.roads[r].slices.size(), 2):
			var slice := _level.roads[r].slices[i]
			var widths := [5.0, 5.0]
			for row in WIDTHS:
				if row[0] == r and slice.at_m >= row[1]:
					widths = [row[2], row[3]]
			_slices.append({"slice": slice, "flat": _flat(slice.place), "right": _flat(slice.right), "widths": widths, "half": slice.half_m})
	for row in VOIDS:
		var road := _level.roads[row[0]]
		var slice := road.slices[road.find_slice(road.points[road.find_point(row[1])].at_m)]
		var middle := _flat(slice.place + slice.right * row[2] * row[3])
		_voids.append(Vector3(middle.x, middle.y, row[4]))
	_dig_lake()
	_make_land()
	_make_ridges()
	_make_bank()
	_save()
	_level.free()
	quit(0)


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


func _find_near(at: Vector2) -> Array:
	var square := Vector2i((at / SQUARE_M).floor())
	if square not in _near:
		var middle := (Vector2(square) + Vector2(0.5, 0.5)) * SQUARE_M
		_near[square] = _slices.filter(func(near: Dictionary) -> bool: return middle.distance_to(near.flat) < FAR_M)
	return _near[square]


## [metres inside the land (under 0: ravine or beyond the coast), height of the lawn]
func _look(at: Vector2) -> Array:
	var inside := INF
	var nearest := INF
	var hug := INF
	var hug_y := 0.0
	var height := 0.0
	var weights := 0.0
	var rough := _noise.get_noise_2dv(at * 2.2)
	var behind: float = (at - _slices[0].flat).dot(-_flat(_slices[0].slice.way))  # the start: lawn right behind it
	for near: Dictionary in _find_near(at):
		var gap: Vector2 = at - near.flat
		var out: float = gap.length() - near.half
		nearest = minf(nearest, out)
		var width: float = near.widths[0 if gap.dot(near.right) < 0.0 else 1]
		if width == HUG_M:
			if behind > -1.0 and at.distance_to(_slices[0].flat) < 12.0:
				out = maxf(out, behind + HUG_M + 1.0)
			if out < hug:
				hug = out
				hug_y = near.slice.place.y
		else:
			width += rough * 2.0
		inside = minf(inside, out - width)
		var weight := 1.0 / (gap.length_squared() + 9.0) ** 2
		height += near.slice.place.y * weight
		weights += weight
	if weights == 0.0:
		return [-FAR_M, 0.0]
	for hole in _voids:
		inside = minf(inside, at.distance_to(Vector2(hole.x, hole.y)) - hole.z + rough * 1.5)
	var shore := _find_shore(at)
	inside = minf(inside, maxf(REACH_M + 9.0 * _noise.get_noise_2dv(at) - nearest, LAKE_LAND_M + rough * 3.0 - shore))
	var hills := smoothstep(5.0, 15.0, nearest) * HILL_M * (0.35 + _noise.get_noise_2dv(at * 0.8 + Vector2(300, 0)))
	height = height / weights * ROAD_PART - LAWN_DOWN_M + hills
	height = lerpf(hug_y - HUG_DOWN_M, height, smoothstep(2.0, 11.0, hug))
	return [inside, lerpf(_lake_y, height, smoothstep(4.5, 8.0, shore))]


# --- The lake

func _dig_lake() -> void:
	var road := _level.roads[LAKE_AT[0]]
	var point := road.points[road.find_point(LAKE_AT[1])]
	var arrival := road.slices[road.find_slice(point.at_m - absf(point.turn_rad) * point.rayon / 2.0 - 1.0)]
	var corner := Vector2(point.en[0], point.en[2])
	for pool in LAKE:
		var at := corner + _flat(arrival.way) * pool.x + _flat(arrival.right) * pool.y
		_pools.append(Vector3(at.x, at.y, pool.z))
	_lake_y = arrival.place.y - LAWN_DOWN_M


## Metres to the water. Under 0: in it.
func _find_shore(at: Vector2) -> float:
	var one := at.distance_to(Vector2(_pools[0].x, _pools[0].y)) - _pools[0].z
	var other := at.distance_to(Vector2(_pools[1].x, _pools[1].y)) - _pools[1].z
	var part := maxf(LAKE_MELT_M - absf(one - other), 0.0) / LAKE_MELT_M
	return minf(one, other) - part * part * LAKE_MELT_M / 4.0


## The line at this many metres from the water.
func _get_shore(out_m: float) -> Array[Vector2]:
	var middle := (Vector2(_pools[0].x, _pools[0].y) + Vector2(_pools[1].x, _pools[1].y)) / 2.0
	var line: Array[Vector2] = []
	for i in LAKE_SIDES:
		var way := Vector2.from_angle(TAU * i / LAKE_SIDES)
		var far := 0.0
		while _find_shore(middle + way * far) < out_m and far < 60.0:
			far += 0.05
		line.append(middle + way * far)
	return line


## A low bank around the water: grass outside, earth towards the water.
func _make_bank() -> void:
	var water := _get_shore(0.0)
	var crest := _get_shore(0.25)
	var foot := _get_shore(0.25 + BANK_M)
	for i in LAKE_SIDES:
		var next := (i + 1) % LAKE_SIDES
		var out3 := Vector3(foot[i].x - water[i].x, 0.0, foot[i].y - water[i].y).normalized()
		var tops: Array[Vector3] = [_raise(crest[i], BANK_UP_M), _raise(crest[next], BANK_UP_M)]
		_add_quad(tops[0], tops[1], _raise(foot[next], -0.02), _raise(foot[i], -0.02), 0.0, 0.0, Vector3.UP)
		_add_quad(tops[0], tops[1], _raise(water[next], -0.05), _raise(water[i], -0.05), 0.1, 0.3, -out3)


func _raise(flat: Vector2, up_m: float) -> Vector3:
	return Vector3(flat.x, _lake_y + up_m, flat.y)


## UV.x: metres from the shore.
func _make_water() -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var rings: Array = [_get_shore(0.05), _get_shore(-1.5)]
	var middle := Vector2.ZERO
	for spot: Vector2 in rings[1]:
		middle += spot / LAKE_SIDES
	for i in LAKE_SIDES:
		var next := (i + 1) % LAKE_SIDES
		for corner: Array in [[rings[0][i], 0.0], [rings[0][next], 0.0], [rings[1][next], 1.5], [rings[0][i], 0.0], [rings[1][next], 1.5], [rings[1][i], 1.5],
				[rings[1][i], 1.5], [rings[1][next], 1.5], [middle, 5.0]]:  # clockwise from above
			tool.set_uv(Vector2(corner[1], 0.0))
			tool.add_vertex(_raise(corner[0], 0.05))
	tool.index()
	var water := MeshInstance3D.new()
	water.name = "Lac"
	water.mesh = tool.commit()
	water.mesh.surface_set_material(0, load("res://art/matieres/eau.tres"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return water


func _make_land() -> void:
	var box := Rect2(_slices[0].flat, Vector2.ZERO)
	for near in _slices:
		box = box.expand(near.flat)
	box = box.grow(REACH_M + 18.0)
	var counts := Vector2i(box.size / CELL_M) + Vector2i.ONE
	var looks := {}
	for x in counts.x + 1:
		for z in counts.y + 1:
			var at := box.position + Vector2(x, z) * CELL_M
			looks[Vector2i(x, z)] = _look(at) + [at]
	for x in counts.x:
		for z in counts.y:
			_cut_cell([looks[Vector2i(x, z)], looks[Vector2i(x + 1, z)], looks[Vector2i(x + 1, z + 1)], looks[Vector2i(x, z + 1)]])


## The part of one square that is land, and the cliff where it ends.
func _cut_cell(corners: Array) -> void:
	var outline: Array[Vector3] = []
	var ends: Array[bool] = []  # this corner and the next one are the edge of a cliff
	for i in 4:
		var here: Array = corners[i]
		var next: Array = corners[(i + 1) % 4]
		if here[0] > 0.0:
			outline.append(Vector3(here[2].x, here[1], here[2].y))
			ends.append(false)
		if (here[0] > 0.0) != (next[0] > 0.0):
			var part: float = here[0] / (here[0] - next[0])
			var flat: Vector2 = here[2].lerp(next[2], part)
			outline.append(Vector3(flat.x, lerpf(here[1], next[1], part), flat.y))
			ends.append(here[0] > 0.0)
	for i in range(2, outline.size()):
		_add_face("ground", [outline[0], outline[i - 1], outline[i]], [0.0, 0.0, 0.0], Vector3.UP)
	for i in outline.size():
		if ends[i]:
			_add_cliff(outline[i], outline[(i + 1) % outline.size()])


func _add_cliff(from: Vector3, to: Vector3) -> void:
	var one := _get_cliff(from)
	var other := _get_cliff(to)
	for row in ROWS.size() - 1:
		_add_quad(one[row], other[row], other[row + 1], one[row + 1], ROWS[row].y, ROWS[row + 1].y, _get_out(from))


func _get_cliff(lip: Vector3) -> Array[Vector3]:
	var out := _get_out(lip)
	var places: Array[Vector3] = []
	for row in ROWS:
		var rough := 0.0 if row.y == 0.0 else 0.9 * _noise.get_noise_3d(lip.x * 5.0, row.y * 9.0, lip.z * 5.0)
		places.append(lip + out * (row.x + rough) + Vector3.DOWN * row.y)
	return places


## Towards the void, from its edge.
func _get_out(lip: Vector3) -> Vector3:
	var at := _flat(lip)
	var slope := Vector2(_look(at + Vector2(0.3, 0))[0] - _look(at - Vector2(0.3, 0))[0], _look(at + Vector2(0, 0.3))[0] - _look(at - Vector2(0, 0.3))[0])
	return -Vector3(slope.x, 0.0, slope.y).normalized()


# --- The ridge under the path

func _make_ridges() -> void:
	for r in _level.roads.size():
		var road := _level.roads[r]
		var kept: Array[LevelRoad.Slice] = []
		for i in road.slices.size():
			var slice := road.slices[i]
			var is_bare := BARE.any(func(row: Array) -> bool: return row[0] == r and slice.at_m >= row[1] and slice.at_m <= row[2])
			if is_bare:
				_add_ridge(kept)
				kept.clear()
			elif i % RIDGE_STEP == 0 or i == road.slices.size() - 1:
				kept.append(slice)
		_add_ridge(kept)


func _add_ridge(kept: Array[LevelRoad.Slice]) -> void:
	for i in kept.size() - 1:
		for side: float in [-1.0, 1.0]:
			_add_ridge_piece(_get_ridge(kept[i], side), _get_ridge(kept[i + 1], side), kept[i].right * side)
	if kept.size() > 1:
		for end: Array in [[kept[0], -1.0], [kept[-1], 1.0]]:
			_add_ridge_piece(_get_ridge(end[0], -1.0), _get_ridge(end[0], 1.0), end[0].way * end[1])


func _add_ridge_piece(one: Array[Vector3], other: Array[Vector3], out: Vector3) -> void:
	for row in RIDGE_ROWS.size() - 1:
		_add_quad(one[row], other[row], other[row + 1], one[row + 1], RIDGE_ROWS[row].y, RIDGE_ROWS[row + 1].y, out)


func _get_ridge(slice: LevelRoad.Slice, side: float) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for row in RIDGE_ROWS:
		var rough := 0.35 * _noise.get_noise_3d(slice.place.x * 5.0, row.y * 9.0 + side * 40.0, slice.place.z * 5.0)
		places.append(slice.get_corner(side, row.x - RIDGE_IN_M + rough, -row.y))
	return places


# --- Meshes

func _add_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, top_m: float, low_m: float, out: Vector3) -> void:
	_add_face("cliff", [a, b, c], [top_m, top_m, low_m], out)
	_add_face("cliff", [a, c, d], [top_m, low_m, low_m], out)


## The front of a face is where its corners turn clockwise.
func _add_face(kind: String, corners: Array, depths: Array, out: Vector3) -> void:
	if (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(out) < 0.0:
		corners = [corners[0], corners[2], corners[1]]
		depths = [depths[0], depths[2], depths[1]]
	var number := floori((corners[0] + corners[1] + corners[2]).z / 3.0 / CHUNK_M)
	if number not in _chunks:
		_chunks[number] = {}
	if kind not in _chunks[number]:
		_chunks[number][kind] = SurfaceTool.new()
		_chunks[number][kind].begin(Mesh.PRIMITIVE_TRIANGLES)
	var tool: SurfaceTool = _chunks[number][kind]
	for i in 3:
		tool.set_uv(Vector2(depths[i], 0.0))
		tool.set_smooth_group(0)
		tool.add_vertex(corners[i])


func _save() -> void:
	var root := Node3D.new()
	root.name = "Terrain"
	var total := 0
	for number: int in _chunks:
		var mesh := ArrayMesh.new()
		var joined := SurfaceTool.new()
		joined.begin(Mesh.PRIMITIVE_TRIANGLES)
		for kind: String in _chunks[number]:
			var tool: SurfaceTool = _chunks[number][kind]
			tool.generate_normals()
			tool.index()
			joined.append_from(tool.commit(), 0, Transform3D.IDENTITY)
		joined.commit(mesh)
		mesh.surface_set_material(0, load("res://art/matieres/ile.tres"))
		var piece := MeshInstance3D.new()
		piece.name = "Terrain%d" % -number
		piece.mesh = mesh
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(piece)
		piece.owner = root
		var triangles := mesh.surface_get_array_index_len(0) / 3
		total += triangles
		print("TERRAIN %s : %d triangles" % [piece.name, triangles])
	var water := _make_water()
	root.add_child(water)
	water.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	var problem := ResourceSaver.save(scene, TARGET, ResourceSaver.FLAG_COMPRESS)
	print("TERRAIN %d pièces, %d triangles, %d Ko, erreur %d" % [_chunks.size(), total, FileAccess.get_file_as_bytes(TARGET).size() / 1024, problem])
	root.free()
