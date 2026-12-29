# Makes the bare land of the island: one single piece of land, with the path set in it, five gashes, a lake, and the sea around.
# Reads the level, never changes it. Everything is told from named points of the path. Writes res://art/ile/terrain.scn.
# The land is a sheet of triangles over points: the edges of the path, the lips and feet of the gashes, the coast, then a loose grid.
# From the root: godot --headless --path jeu --script "$PWD/docs/artiste/modeles/ile_terrain.gd"
extends SceneTree

const LEVEL := "res://niveaux/tutoriel.json"
const TARGET := "res://art/ile/terrain.scn"
const CHUNK_M := 48.0  # pieces along the path: the phone skips those that are not seen
const GRID_M := 4.2

# --- The lawn
const LAWN_DOWN_M := 0.17  # under the floor, where it touches the path
const IN_SLAB_M := 0.5  # under the path, hidden in its slab
const WALL_OUT_M := 0.55  # the lawn begins under the outside of a wall
const BASE_Y := -0.7  # the plain, far from any path
const HILL_HALF_M := 10.0  # a hill has lost half of its height this far from the path it carries
const DIP_M := 1.3  # hollows, never bumps: the lawn stays under the path
const EDGE_STEP_M := 1.6

# --- What breaks the evenness, small and far from the path: nothing changes nearer than CALM_M
const CALM_M := 6.0
const ROUGH_UP_M := 0.45
const NO_BUMP := Rect2(-4.0, -214.0, 22.0, 90.0)  # x, z: under the long flight of the user
## Knolls (hollows under 0): [road, point, metres after it, side (-1 left), metres out from the edge, radius, height]
const KNOLLS: Array[Array] = [
	[0, "depart", 12.0, -1.0, 15.0, 9.0, 1.5], [0, "relais elan", 10.0, 1.0, 14.0, 9.0, 1.3], [0, "poche", 2.0, 1.0, 17.0, 9.0, 1.6],
	[0, "apres", 4.0, -1.0, 21.0, 8.0, 1.4], [0, "choix", 8.0, -1.0, 13.0, 7.0, -0.8], [0, "detour 1", 22.0, 1.0, 14.0, 8.0, 1.2],
	[1, "sable jaune", 0.0, 1.0, 18.0, 9.0, 1.6], [0, "grande montee", 12.0, 1.0, 17.0, 8.0, -0.9], [0, "sommet", 6.0, -1.0, 16.0, 8.0, 1.3],
	[0, "ile", 20.0, 1.0, 14.0, 8.0, 1.4], [0, "ile", 24.0, -1.0, 13.0, 7.0, 1.0]]
## Small steps of rock with a rim, the lawn on top: [road, point, metres after it, side, metres out, radius of each step, height of one step]
const OUTCROPS: Array[Array] = [
	[0, "depart", 22.0, -1.0, 14.0, [4.6, 2.5], 1.0], [0, "poche", 5.0, 1.0, 16.0, [5.0, 2.7], 1.0], [0, "apres", 8.0, -1.0, 18.0, [4.2, 2.3], 0.9],
	[0, "sommet", 2.0, -1.0, 16.0, [4.0], 1.0], [0, "ile", 16.0, 1.0, 14.0, [4.2, 2.3], 0.9]]
const OUTCROP_SIDES := 9
const ROCKS := 999  # their piece of the land
const OUTCROP_SUNK_M := 1.0
const OUTCROP_IN_M := 0.25  # from the foot of a step to its top

# --- The coast and the sea
const COAST_M := 17.0  # of land beside the path
const OTHER_LAND_M := 9.0  # beside a gash and the lake
const ROUND_M := 45.0  # bays narrower than twice this are filled
const COAST_ROUGH_M := 7.0
## Points of land (coves under 0): [road, point, metres after it, side, metres out to the sea, half of the width]
const CAPES: Array[Array] = [
	[0, "depart", 20.0, -1.0, 8.0, 10.0], [0, "virage gauche", 4.0, 1.0, -5.0, 8.0], [0, "relais elan", 14.0, 1.0, 4.0, 8.0], [0, "belvedere", 6.0, 1.0, -5.0, 8.0], [0, "poche", 4.0, 1.0, 9.0, 10.0],
	[0, "apres", 6.0, -1.0, 8.0, 9.0], [0, "choix", 12.0, -1.0, -5.0, 8.0], [1, "sable jaune", 2.0, 1.0, 9.0, 10.0], [1, "bas jaune", 10.0, 1.0, -4.0, 8.0],
	[0, "sommet", 4.0, -1.0, 8.0, 9.0], [0, "sommet", -8.0, 1.0, 5.0, 7.0], [0, "ile", 18.0, 1.0, 7.0, 9.0], [0, "ile", 6.0, 1.0, -3.0, 6.0]]
const COAST_LIP_Y := -1.9
const SEA_Y := -5.6
const SEA_FAR_M := 3000.0
## Picture of the metres to the water's edge, one pixel for each metre: rings of triangles crossed each other in the coves and made streaks.
const SHORE_MAP := "res://art/ile/rivage.res"
const SEA_LOOK := "res://art/matieres/mer.tres"
const SHORE_FAR_M := 20.0

# --- Gashes: [road, point, y of the bottom, outline as (metres right, metres ahead) seen by a ball that rolls there]. The path cuts itself out of it.
# Wide beside the path: at 30 m/s a hole is seen by its sides, long before its lip.
const GASHES: Array[Array] = [
	[0, "bord du vide 2", -4.6, [Vector2(-3, -18), Vector2(-7, -20.5), Vector2(-11, -20), Vector2(-15, -15), Vector2(-16.5, -7), Vector2(-17, 1), Vector2(-15, 10), Vector2(-9, 16), Vector2(-1, 18), Vector2(5, 15), Vector2(7, 9), Vector2(6, 4), Vector2(0, 0), Vector2(-3, -10)]],
	[0, "planche ouverte", -4.6, [Vector2(-2, 0), Vector2(-6, -2.5), Vector2(-12, -4), Vector2(-17, -1), Vector2(-18, 5), Vector2(-14, 10), Vector2(-8, 11), Vector2(-3.5, 8.2), Vector2(3.5, 8.2), Vector2(6.5, 8), Vector2(7.9, 4), Vector2(6.8, 0), Vector2(3.5, -0.3)]],
	[0, "petit trou", -4.6, [Vector2(0, -6.5), Vector2(-7, -8.5), Vector2(-14, -8.5), Vector2(-19, -3), Vector2(-19, 3), Vector2(-14, 7), Vector2(-9, 6.5), Vector2(-5, 2.6), Vector2(5, 2.6), Vector2(8, 7), Vector2(13, 9), Vector2(19, 6.5), Vector2(20, 2), Vector2(18, -4), Vector2(12, -8), Vector2(6, -8.5)]],
	[1, "trou jaune", -4.6, [Vector2(-4, -0.8), Vector2(-8, 0.8), Vector2(-12, 4), Vector2(-13, 7.5), Vector2(-10, 8.5), Vector2(-6, 6.8), Vector2(6, 6.8), Vector2(10, 10), Vector2(16, 10), Vector2(20, 5), Vector2(19, -1), Vector2(14, -5), Vector2(8, -4.5), Vector2(4, -1.5)]],
	[0, "grand trou", -7.5, [Vector2(0, -7.5), Vector2(-8, -10), Vector2(-15, -9.5), Vector2(-21, -5), Vector2(-22, 1), Vector2(-19, 6), Vector2(-13, 8), Vector2(-9, 6), Vector2(-7, 3.9), Vector2(7, 3.9), Vector2(9, 6), Vector2(13, 8), Vector2(19, 6), Vector2(22, 1), Vector2(21, -5), Vector2(15, -9.5), Vector2(8, -10)]]]
const BRIDGES: Array[Array] = [[0, "planche ouverte", "planche fin"]]  # the path passes over the gash
const LIP_STEP_M := 0.9
const FOOT_IN_M := 0.75
const APRON_OUT_M := 0.02
const APRON_UNDER_M := 0.03  # under the floor
const SLAB_SHOWN_M := 0.9  # beside a gash, the side of the path is seen that much

# --- The lake: round pools that melt into one, outside a turn: [metres ahead of the corner, metres to the right, radius], seen by a ball that arrives
const LAKE_AT: Array = [0, "detour 2"]
const LAKE: Array[Vector3] = [Vector3(15.5, -4.0, 7.5), Vector3(10.0, -16.0, 7.0)]
const LAKE_MELT_M := 9.0
const LAKE_SIDES := 44
const LAKE_Y := -1.0
const BANK_UP_M := 0.25

enum Kind {LAWN, EARTH, SAND, GASH, ROCK}

var _level: Level
var _slices: Array[Dictionary] = []
var _runs: Array[PackedVector2Array] = []  # the floor and its walls, from one hole to the next
var _noise := FastNoiseLite.new()
var _dice := RandomNumberGenerator.new()
var _pools: Array[Vector3] = []  # x, z, radius
var _lake := PackedVector2Array()
var _gashes: Array[Dictionary] = []  # {outline, bottom}
var _knolls: Array[Dictionary] = []  # {at, radius, height}
var _coast := PackedVector2Array()
var _coast_out := PackedVector2Array()  # its directions
var _foot := PackedVector2Array()  # of the cliff of the coast
var _spots := PackedVector2Array()
var _heights := PackedFloat32Array()
var _depths := PackedFloat32Array()  # metres under the lip of a gash or of the coast
var _tide: Array[PackedVector2Array] = []  # where the sand goes under the sea: [from, to], the water on the same side of all
var _cells := {}  # square of 2 m -> numbers of spots
var _chunks := {}


func _init() -> void:
	_noise.seed = 7
	_noise.frequency = 0.045
	_noise.fractal_octaves = 2
	_dice.seed = 5
	_level = Level.open(LEVEL)
	_read_roads()
	for row in KNOLLS:
		_knolls.append({"at": _get_beside(row), "radius": row[5], "height": row[6]})
	_dig_lake()
	_cut_gashes()
	_draw_coast()
	_put_gashes()
	_put_edges()
	_put_lake()
	_put_coast()
	_put_grid()
	_join_spots()
	_put_outcrops()
	_save_shore_map()
	_save()
	_level.free()
	quit(0)


func _flat(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


# --- The path

func _read_roads() -> void:
	for r in _level.roads.size():
		var road := _level.roads[r]
		var run: Array[LevelRoad.Slice] = []
		for i in road.slices.size():
			var slice := road.slices[i]
			if i % 2 == 0 or not slice.has_floor or not road.slices[i - 1].has_floor:
				_slices.append({"slice": slice, "flat": _flat(slice.place), "half": slice.half_m})
			var is_over := not slice.has_floor or _is_bridge(r, slice.at_m)
			run.append(slice)
			if is_over:
				_add_run(run)
				run = []


func _is_bridge(r: int, at_m: float) -> bool:
	var road := _level.roads[r]
	return BRIDGES.any(func(row: Array) -> bool: return row[0] == r and at_m > road.points[road.find_point(row[1])].at_m - 0.01 and at_m < road.points[road.find_point(row[2])].at_m - 0.01)


func _add_run(run: Array[LevelRoad.Slice]) -> void:
	if run.size() < 3:
		return
	var outline := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		var line := PackedVector2Array()
		for i in run.size():
			var kind: String = run[mini(i, run.size() - 2)].point["gauche" if side < 0.0 else "droite"]
			var corner := run[i].get_corner(side, WALL_OUT_M if kind == "mur" else 0.0)
			if run[i] == _level.roads[0].slices[0]:
				corner -= run[i].way * WALL_OUT_M  # the walls across both ends of the level
			elif run[i] == _level.roads[0].slices[-1]:
				corner += run[i].way * WALL_OUT_M
			line.append(_flat(corner))
		if side > 0.0:
			line.reverse()
		outline.append_array(line)
	_runs.append(outline)


## The floor of the path nearest to this place: [height, metres outside its edge (under 0: on it)]
func _find_floor(at: Vector2) -> Array:
	var best := INF
	var y := 0.0
	for near in _slices:
		var gap: Vector2 = at - near.flat
		var out: float = absf(gap.dot(_flat(near.slice.right))) - near.half
		var along: float = gap.dot(_flat(near.slice.way))
		var far := Vector2(maxf(out, 0.0), maxf(absf(along) - 0.5, 0.0)).length() if out > 0.0 or absf(along) > 0.5 else out
		if far < best:
			best = far
			y = near.slice.place.y + near.slice.slope * clampf(along, -0.6, 0.6)
	return [y, best]


func _is_on_path(at: Vector2) -> bool:
	return _runs.any(func(run: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, run))


func _get_gap(at: Vector2, outline: PackedVector2Array) -> float:
	var best := INF
	for i in outline.size():
		best = minf(best, at.distance_squared_to(Geometry2D.get_closest_point_to_segment(at, outline[i], outline[(i + 1) % outline.size()])))
	return sqrt(best)


## [road, point, metres after it, side, metres out from the edge]
func _get_beside(row: Array) -> Vector2:
	var road := _level.roads[row[0]]
	return _flat(road.slices[road.find_slice(road.points[road.find_point(row[1])].at_m + row[2])].get_corner(row[3], row[4]))


# --- The height of the lawn

func _get_bump(at: Vector2, nearest: float) -> float:
	if NO_BUMP.has_point(at):
		return 0.0
	var bump := ROUGH_UP_M * 2.0 * _noise.get_noise_2dv(at * 2.6 + Vector2(40, 300))
	for knoll in _knolls:
		var part := clampf(1.0 - (at.distance_to(knoll.at) / knoll.radius) ** 2, 0.0, 1.0)
		bump += knoll.height * part * part
	return bump * smoothstep(CALM_M, CALM_M + 5.0, nearest)


## The path pulls the land to its own height: a high path lies on a hill, whose sides go down to the plain.
func _get_lawn(at: Vector2) -> float:
	var height := BASE_Y * 4.0 / HILL_HALF_M ** 2
	var weights := 4.0 / HILL_HALF_M ** 2
	var nearest := INF
	var low := INF
	for near in _slices:
		var out: float = maxf(at.distance_to(near.flat) - near.half, 0.0)
		if out > 60.0:
			continue
		nearest = minf(nearest, out)
		if out < 2.0:
			low = minf(low, near.slice.place.y)
		var weight := 1.0 / (out + 0.3) ** 3
		height += (near.slice.place.y - LAWN_DOWN_M) * weight
		weights += weight
	height /= weights
	height -= DIP_M * smoothstep(4.0, 14.0, nearest) * clampf(0.5 + 1.3 * _noise.get_noise_2dv(at), 0.0, 1.0)
	if _coast:
		height = lerpf(COAST_LIP_Y + 0.6 * _noise.get_noise_2dv(at * 2.0), height, smoothstep(-1.0, 12.0, _get_gap(at, _coast)))
	height += _get_bump(at, nearest) * (smoothstep(-2.0, 5.0, _get_gap(at, _coast)) if _coast else 1.0)
	height = lerpf(LAKE_Y + BANK_UP_M, height, smoothstep(0.5, 9.0, _find_shore(at)))
	return minf(height, low - LAWN_DOWN_M)


# --- The lake

func _get_arrival(r: int, point_name: String) -> Transform3D:
	var road := _level.roads[r]
	var point := road.points[road.find_point(point_name)]
	var before := road.slices[road.find_slice(point.at_m - absf(point.turn_rad) * point.rayon / 2.0 - 1.0)]
	return Transform3D(Basis(before.right, Vector3.UP, -before.way), Vector3(point.en[0], point.en[1], point.en[2]))


func _dig_lake() -> void:
	var frame := _get_arrival(LAKE_AT[0], LAKE_AT[1])
	for pool in LAKE:
		var at := _flat(frame * Vector3(pool.y, 0.0, -pool.x))
		_pools.append(Vector3(at.x, at.y, pool.z))
	_lake = _get_shore(0.3)


## Metres to the water. Under 0: in it.
func _find_shore(at: Vector2) -> float:
	var one := at.distance_to(Vector2(_pools[0].x, _pools[0].y)) - _pools[0].z
	var other := at.distance_to(Vector2(_pools[1].x, _pools[1].y)) - _pools[1].z
	var part := maxf(LAKE_MELT_M - absf(one - other), 0.0) / LAKE_MELT_M
	return minf(one, other) - part * part * LAKE_MELT_M / 4.0


## The line at this many metres from the water.
func _get_shore(out_m: float) -> PackedVector2Array:
	var middle := (Vector2(_pools[0].x, _pools[0].y) + Vector2(_pools[1].x, _pools[1].y)) / 2.0
	var line := PackedVector2Array()
	for i in LAKE_SIDES:
		var way := Vector2.from_angle(TAU * i / LAKE_SIDES)
		var far := 0.0
		while _find_shore(middle + way * far) < out_m and far < 60.0:
			far += 0.05
		line.append(middle + way * far)
	return line


func _put_lake() -> void:
	for at in _lake:
		_add_spot(at, LAKE_Y + BANK_UP_M)
	for at in _get_shore(-0.7):
		_add_spot(at, LAKE_Y - 0.6)
	for pool in _pools:
		_add_spot(Vector2(pool.x, pool.y), LAKE_Y - 0.9)


# --- The gashes

func _cut_gashes() -> void:
	for row in GASHES:
		var road := _level.roads[row[0]]
		var point := road.points[road.find_point(row[1])]
		var frame := _get_arrival(row[0], row[1])
		var outline := PackedVector2Array()
		for corner: Vector2 in row[3]:
			outline.append(_flat(frame * Vector3(corner.x, 0.0, -corner.y)))
		for turn in 2:
			outline = _soften(outline)
		var pieces: Array[PackedVector2Array] = [outline]
		for run in _runs:
			var left: Array[PackedVector2Array] = []
			for piece in pieces:
				left.append_array(Geometry2D.clip_polygons(piece, run))
			pieces = left
		for piece in pieces:
			if _get_area(piece) > 4.0:
				_gashes.append({"outline": piece, "bottom": row[2]})
		print("TERRAIN entaille %s : %d morceau(x)" % [point.nom, pieces.size()])


func _soften(outline: PackedVector2Array) -> PackedVector2Array:
	var soft := PackedVector2Array()
	for i in outline.size():
		var next := outline[(i + 1) % outline.size()]
		soft.append(outline[i].lerp(next, 0.25))
		soft.append(outline[i].lerp(next, 0.75))
	return soft


func _get_area(outline: PackedVector2Array) -> float:
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()]) / 2.0
	return absf(area)


func _put_gashes() -> void:
	for gash in _gashes:
		var line := _walk(gash.outline, LIP_STEP_M)
		var on_path: Array[bool] = []
		for at in line:
			on_path.append(_runs.any(func(run: PackedVector2Array) -> bool: return _get_gap(at, run) < 0.03))
			_add_spot(at, _find_floor(at)[0] - SLAB_SHOWN_M if on_path[-1] else _get_lawn(at) - 0.15, SLAB_SHOWN_M if on_path[-1] else 0.0, 0.3)
		for i in line.size():
			if on_path[i - 1] and on_path[i]:
				_hang_apron(line[i - 1], line[i], gash.outline)
		for foot in Geometry2D.offset_polygon(gash.outline, -FOOT_IN_M, Geometry2D.JOIN_ROUND):
			for at in _walk(foot, LIP_STEP_M * 1.3):
				_add_spot(at, gash.bottom + 0.5 * _dice.randf(), 4.0, 0.4)
		for foot in Geometry2D.offset_polygon(gash.outline, -FOOT_IN_M - 2.4, Geometry2D.JOIN_ROUND):
			for at in _walk(foot, 2.8):
				_add_spot(at, gash.bottom + 0.2 - 0.5 * _dice.randf(), 4.6, 1.0)


## The side of the path is drawn like the gash, with its pale edge, or the landing looked like a step.
func _hang_apron(from: Vector2, to: Vector2, outline: PackedVector2Array) -> void:
	var out := (to - from).normalized().orthogonal()
	if not Geometry2D.is_point_in_polygon((from + to) / 2.0 + out * 0.1, outline):
		out = -out
	var corners: Array[Vector3] = []
	for at: Vector2 in [from, to]:
		var floor_y: float = _find_floor(at)[0]
		at += out * APRON_OUT_M
		corners.append(Vector3(at.x, floor_y - APRON_UNDER_M, at.y))
		corners.append(Vector3(at.x, floor_y - SLAB_SHOWN_M - 0.05, at.y))
	for three: Array in [[0, 1, 2], [2, 1, 3]]:
		var face: Array = three.map(func(i: int) -> Vector3: return corners[i])
		var depths: Array = three.map(func(i: int) -> float: return SLAB_SHOWN_M if i % 2 else 0.0)
		if (face[2] - face[0]).cross(face[1] - face[0]).dot(Vector3(out.x, 0.0, out.y)) < 0.0:
			face.reverse()
			depths.reverse()
		_draw_face(Kind.GASH, face, depths)


# --- The coast

func _draw_coast() -> void:
	var wide := PackedVector2Array()
	var parts: Array[PackedVector2Array] = _runs.duplicate()
	for gash in _gashes:
		parts.append(gash.outline)
	parts.append(_lake)
	var waiting := parts.map(func(part: PackedVector2Array) -> PackedVector2Array: return _get_largest(Geometry2D.offset_polygon(part, ROUND_M + (COAST_M if part in _runs else OTHER_LAND_M), Geometry2D.JOIN_ROUND)))
	wide = waiting[0]
	for part: PackedVector2Array in waiting.slice(1):
		wide = _get_largest(Geometry2D.merge_polygons(wide, part))
	var line := _walk(_get_largest(Geometry2D.offset_polygon(wide, -ROUND_M, Geometry2D.JOIN_ROUND)), 2.0)
	if Geometry2D.is_polygon_clockwise(line):
		line.reverse()
	for i in line.size():
		var out := -(line[(i + 1) % line.size()] - line[i - 1]).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon(line[i] + out * 0.5, line):
			out = -out
		_coast_out.append(out)
		_coast.append(line[i] + out * COAST_ROUGH_M * (_noise.get_noise_2dv(line[i] * 0.8 + Vector2(90, 0)) + 0.25 * _noise.get_noise_2dv(line[i] * 3.0)))
	for row in CAPES:
		var beside := _get_beside([row[0], row[1], row[2], row[3], 0.0])
		var nearest := 0
		for i in line.size():
			if line[i].distance_to(beside) < line[nearest].distance_to(beside):
				nearest = i
		for i in line.size():
			_coast[i] += _coast_out[nearest] * row[4] * exp(-(line[i].distance_to(line[nearest]) / row[5]) ** 2)
	for i in _coast.size():
		var out := -(_coast[(i + 1) % _coast.size()] - _coast[i - 1]).normalized().orthogonal()
		_coast_out[i] = out if out.dot(_coast_out[i]) > 0.0 else -out


func _get_largest(outlines: Array[PackedVector2Array]) -> PackedVector2Array:
	var best := outlines[0]
	for outline in outlines:
		if _get_area(outline) > _get_area(best):
			best = outline
	return best


func _get_coast(out_m: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in _coast.size():
		line.append(_coast[i] + _coast_out[i] * out_m)
	return line


func _put_coast() -> void:
	_foot = _get_coast(1.5)
	for i in _coast.size():
		_add_spot(_coast[i], _get_lawn(_coast[i]), 0.0, 0.3)
		_add_spot(_foot[i], SEA_Y + 0.9 + 0.3 * _dice.randf(), 1.6, 0.3)
	for at in _get_coast(8.0):
		_add_spot(at, SEA_Y - 0.6, 0.0, 0.8)


# --- Steps of rock

## Laid over the lawn, their feet under it: a wall of rock in front, towards the path; behind, the lawn goes up to its top.
func _put_outcrops() -> void:
	_dice.seed = 7  # their own draw: a change of a gash leaves them as they are
	for row in OUTCROPS:
		var first := _get_beside(row)
		var front: Vector2 = (_get_beside([row[0], row[1], row[2], row[3], 0.0]) - first).normalized().rotated(_dice.randf_range(-0.6, 0.6))
		for k in row[5].size():
			var middle: Vector2 = first - front * (row[5][0] - row[5][k]) * 0.5  # the higher step stands behind the lower one
			var top: float = _get_lawn(middle) + row[6] * (k + 1)
			var rings: Array[PackedVector3Array] = [[], [], []]  # foot, rim, where the lawn begins
			for i in OUTCROP_SIDES:
				var angle := TAU * (i + _dice.randf_range(-0.25, 0.25)) / OUTCROP_SIDES
				var way := (Vector2(0.8, 1.3) * Vector2.from_angle(angle)).rotated(front.angle())
				var out: float = row[5][k] * _dice.randf_range(0.8, 1.15)
				var outs := [out, out - OUTCROP_IN_M, out - OUTCROP_IN_M - _dice.randf_range(0.1, 0.6)]
				var down: float = row[6] * (k + 1.5) * smoothstep(0.35, -0.9, cos(angle)) + 0.25 * _dice.randf()
				for ring in 3:
					var at: Vector2 = middle + way * outs[ring]
					rings[ring].append(Vector3(at.x, _get_lawn(at) - OUTCROP_SUNK_M - down if ring == 0 else top - down, at.y))
			for i in OUTCROP_SIDES:
				for ring in 2:
					_draw_rock_face(Kind.ROCK, [rings[ring][i - 1], rings[ring][i], rings[ring + 1][i]], middle)
					_draw_rock_face(Kind.ROCK, [rings[ring][i - 1], rings[ring + 1][i], rings[ring + 1][i - 1]], middle)
				_draw_rock_face(Kind.LAWN, [rings[2][i - 1], rings[2][i], Vector3(middle.x, top - 0.1, middle.y)], middle)


func _draw_rock_face(kind: Kind, corners: Array, middle: Vector2) -> void:
	var out := (corners[2] - corners[0] as Vector3).cross(corners[1] - corners[0])
	if out.dot((corners[0] + corners[1] + corners[2]) / 3.0 - Vector3(middle.x, corners[0].y - 3.0, middle.y)) < 0.0:
		corners.reverse()
	_draw_face(kind, corners, [0.0, 0.0, 0.0], ROCKS)


# --- Spots, then triangles

func _add_spot(at: Vector2, y: float, depth := 0.0, near_m := 0.15) -> void:
	var cell := Vector2i((at / 2.0).floor())
	for x in range(-1, 2):
		for z in range(-1, 2):
			for i: int in _cells.get(cell + Vector2i(x, z), []):
				if _spots[i].distance_to(at) < near_m:
					return
	_cells.get_or_add(cell, []).append(_spots.size())
	_spots.append(at)
	_heights.append(y)
	_depths.append(depth)


## Places along a closed line, its sharp corners kept.
func _walk(outline: PackedVector2Array, step_m: float) -> PackedVector2Array:
	var line := PackedVector2Array([outline[0]])
	for i in range(1, outline.size() + 1):
		var next := outline[i % outline.size()]
		var way := outline[i - 1].direction_to(next)
		var is_corner := absf(way.angle_to(next.direction_to(outline[(i + 1) % outline.size()]))) > 0.6
		while line[-1].distance_to(next) > step_m * 1.5:
			line.append(line[-1].move_toward(next, step_m))
		if i < outline.size() and (is_corner or line[-1].distance_to(next) > step_m * 0.7):
			line.append(next)
	return line


func _put_edges() -> void:
	for run in _runs:
		for at in _walk(run, EDGE_STEP_M):
			if not _runs.any(func(other: PackedVector2Array) -> bool: return other != run and Geometry2D.is_point_in_polygon(at, other)):
				_add_spot(at, _find_floor(at)[0] - LAWN_DOWN_M, 0.0, 0.5)
	for road in _level.roads:
		for i in range(0, road.slices.size(), 5):
			if _is_on_path(_flat(road.slices[i].place)):
				_add_spot(_flat(road.slices[i].place), road.slices[i].place.y - IN_SLAB_M, 0.0, 1.0)


func _put_grid() -> void:
	var box := Rect2(_coast[0], Vector2.ZERO)
	for at in _coast:
		box = box.expand(at)
	var counts := Vector2i(box.size / GRID_M) + Vector2i.ONE
	for x in counts.x:
		for z in counts.y:
			var at := box.position + (Vector2(x + 0.5 * (z % 2), z) + Vector2(_dice.randf(), _dice.randf()) * 0.35) * GRID_M
			if not Geometry2D.is_point_in_polygon(at, _coast) or _is_on_path(at) or _find_shore(at) < 1.0:
				continue
			if _gashes.any(func(gash: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(at, gash.outline)):
				continue
			_add_spot(at, _get_lawn(at), 0.0, 1.7)


func _join_spots() -> void:
	var numbers := Geometry2D.triangulate_delaunay(_spots)
	for i in range(0, numbers.size(), 3):
		var three := [numbers[i], numbers[i + 1], numbers[i + 2]]
		var a := _spots[three[0]]
		var b := _spots[three[1]]
		var c := _spots[three[2]]
		if absf((b - a).cross(c - a)) < 0.002:
			continue
		var middle := (a + b + c) / 3.0
		var kind := Kind.LAWN
		if not Geometry2D.is_point_in_polygon(middle, _coast):
			if (b - a).length() > 25.0 or (c - a).length() > 25.0:
				continue  # across a bay
			kind = Kind.EARTH if Geometry2D.is_point_in_polygon(middle, _foot) else Kind.SAND
		elif _gashes.any(func(gash: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(middle, gash.outline)):
			kind = Kind.GASH
		elif Geometry2D.is_point_in_polygon(middle, _lake):
			kind = Kind.EARTH
		elif three.any(func(number: int) -> bool: return _depths[number] > 0.0):
			kind = Kind.EARTH  # in a corner of the coast, a face that goes down to the foot of the cliff
		_add_face(kind, three)


func _add_face(kind: Kind, three: Array) -> void:
	var corners: Array = three.map(func(i: int) -> Vector3: return Vector3(_spots[i].x, _heights[i], _spots[i].y))
	if (corners[2] - corners[0]).cross(corners[1] - corners[0]).y < 0.0:  # the front of a face is where its corners turn clockwise
		corners = [corners[0], corners[2], corners[1]]
		three = [three[0], three[2], three[1]]
	if kind == Kind.SAND:
		_note_tide(corners)
	_draw_face(kind, corners, three.map(func(i: int) -> float: return _depths[i]))


func _note_tide(corners: Array) -> void:
	var cut := PackedVector2Array()
	for i in 3:
		var one: Vector3 = corners[i - 1]
		var other: Vector3 = corners[i]
		if (one.y > SEA_Y) != (other.y > SEA_Y):
			cut.append(_flat(one.lerp(other, (SEA_Y - one.y) / (other.y - one.y))))
	if cut.size() < 2:
		return
	for corner: Vector3 in corners:
		if (cut[1] - cut[0]).cross(_flat(corner) - cut[0]) * (SEA_Y - corner.y) < -0.001:
			cut.reverse()
			break
	_tide.append(cut)


func _draw_face(kind: Kind, corners: Array, depths: Array, number := 0) -> void:
	if number != ROCKS:
		number = floori((corners[0] + corners[1] + corners[2]).z / 3.0 / CHUNK_M)
	var tools: Dictionary = _chunks.get_or_add(number, {})
	if kind not in tools:
		tools[kind] = SurfaceTool.new()
		tools[kind].begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		tools[kind].set_uv(Vector2(depths[i], kind))
		tools[kind].set_smooth_group(0 if kind in [Kind.LAWN, Kind.SAND] else -1)
		tools[kind].add_vertex(corners[i])


# --- Water

## UV.x: metres from the shore. rings: [line, metres]
func _make_water(water_name: String, rings: Array[Array], y: float, material: String) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for k in rings.size() - 1:
		var one: PackedVector2Array = rings[k][0]
		var other: PackedVector2Array = rings[k + 1][0]
		for i in one.size():
			var next := (i + 1) % one.size()
			for three: Array in [[[one[i], k], [one[next], k], [other[next], k + 1]], [[one[i], k], [other[next], k + 1], [other[i], k + 1]]]:
				if (three[1][0] - three[0][0]).cross(three[2][0] - three[0][0]) < 0.0:
					three = [three[0], three[2], three[1]]
				for corner: Array in three:
					tool.set_uv(Vector2(rings[corner[1]][1], 0.0))
					tool.add_vertex(Vector3(corner[0].x, y, corner[0].y))
	tool.index()
	var water := MeshInstance3D.new()
	water.name = water_name
	water.mesh = tool.commit()
	water.mesh.surface_set_material(0, load(material))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return water


func _make_lake() -> MeshInstance3D:
	var middle := PackedVector2Array()
	middle.resize(LAKE_SIDES)
	middle.fill((Vector2(_pools[0].x, _pools[0].y) + Vector2(_pools[1].x, _pools[1].y)) / 2.0)
	return _make_water("Lac", [[_get_shore(0.2), 0.0], [_get_shore(-1.5), 1.5], [middle, 5.0]], LAKE_Y, "res://art/matieres/eau.tres")


func _make_sea() -> MeshInstance3D:
	var far := PackedVector2Array()
	var middle := Vector2.ZERO
	for at in _coast:
		middle += at / _coast.size()
	for at in _coast:
		far.append(middle + (at - middle).normalized() * SEA_FAR_M)
	return _make_water("Mer", [[_get_coast(3.0), 0.0], [_get_coast(22.0), 16.0], [far, 60.0]], SEA_Y, SEA_LOOK)


func _save_shore_map() -> void:
	var box := Rect2(_coast[0], Vector2.ZERO)
	for at in _coast:
		box = box.expand(at)
	box = Rect2(box.position.floor(), box.size.ceil()).grow(SHORE_FAR_M + 8.0)
	var size := Vector2i(box.size)
	var metres := PackedFloat32Array()
	metres.resize(size.x * size.y)
	metres.fill(SHORE_FAR_M)
	var asides := metres.duplicate()
	asides.fill(0.0)
	for cut in _tide:
		var near := Rect2(cut[0], Vector2.ZERO).expand(cut[1]).grow(SHORE_FAR_M)
		for z in range(maxi(int(near.position.y - box.position.y), 0), mini(int(near.end.y - box.position.y) + 1, size.y)):
			for x in range(maxi(int(near.position.x - box.position.x), 0), mini(int(near.end.x - box.position.x) + 1, size.x)):
				var at := box.position + Vector2(x + 0.5, z + 0.5)
				var far := at.distance_to(Geometry2D.get_closest_point_to_segment(at, cut[0], cut[1]))
				# Under 0 on the sand. At a corner two edges are as near: the one seen most from its side knows.
				var aside := (cut[1] - cut[0]).normalized().cross(at - cut[0])
				var i := z * size.x + x
				if far < absf(metres[i]) - 0.001 or (far < absf(metres[i]) + 0.001 and absf(aside) > absf(asides[i])):
					metres[i] = far * signf(aside)
					asides[i] = aside
	# Round the folds of the coves, but not the edge itself.
	var soft := metres.duplicate()
	for turn in 3:
		soft = _blur(_blur(soft, size, Vector2i(1, 0)), size, Vector2i(0, 1))
	var picture := Image.create_empty(size.x, size.y, false, Image.FORMAT_RH)
	for z in size.y:
		for x in size.x:
			var i := z * size.x + x
			picture.set_pixel(x, z, Color(lerpf(metres[i], soft[i], smoothstep(1.0, 5.0, metres[i])), 0.0, 0.0))
	var problem := ResourceSaver.save(ImageTexture.create_from_image(picture), SHORE_MAP, ResourceSaver.FLAG_COMPRESS)
	# Written as text: without a screen, Godot saves the other colours of the material as null.
	var sea := FileAccess.get_file_as_string(SEA_LOOK).get_slice("shader_parameter/shore_zone", 0)
	FileAccess.open(SEA_LOOK, FileAccess.WRITE).store_string(sea + "shader_parameter/shore_zone = Vector4(%d, %d, %d, %d)\n" % [box.position.x, box.position.y, box.size.x, box.size.y])
	print("TERRAIN rivage %s, zone %s, %d bords, %d Ko, erreur %d" % [size, box, _tide.size(), FileAccess.get_file_as_bytes(SHORE_MAP).size() / 1024, problem])


## Each value becomes the middle of its neighbours, 3 m on both sides, along one way.
func _blur(metres: PackedFloat32Array, size: Vector2i, way: Vector2i) -> PackedFloat32Array:
	var soft := metres.duplicate()
	for z in size.y:
		for x in size.x:
			var sum := 0.0
			for k in range(-3, 4):
				var at := (Vector2i(x, z) + way * k).clamp(Vector2i.ZERO, size - Vector2i.ONE)
				sum += metres[at.y * size.x + at.x]
			soft[z * size.x + x] = sum / 7.0
	return soft


# --- File

func _save() -> void:
	var root := Node3D.new()
	root.name = "Terrain"
	var total := 0
	for number: int in _chunks:
		var mesh := ArrayMesh.new()
		var joined := SurfaceTool.new()
		joined.begin(Mesh.PRIMITIVE_TRIANGLES)
		for kind: Kind in _chunks[number]:
			var tool: SurfaceTool = _chunks[number][kind]
			tool.generate_normals()
			tool.index()
			joined.append_from(tool.commit(), 0, Transform3D.IDENTITY)
		joined.commit(mesh)
		mesh.surface_set_material(0, load("res://art/matieres/ile.tres"))
		var piece := MeshInstance3D.new()
		piece.name = "TerrainRochers" if number == ROCKS else "Terrain%d" % (10 - number)
		piece.mesh = mesh
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(piece)
		piece.owner = root
		total += mesh.surface_get_array_index_len(0) / 3
	for water: MeshInstance3D in [_make_lake(), _make_sea()]:
		root.add_child(water)
		water.owner = root
		total += water.mesh.surface_get_array_index_len(0) / 3
	var scene := PackedScene.new()
	scene.pack(root)
	var problem := ResourceSaver.save(scene, TARGET, ResourceSaver.FLAG_COMPRESS)
	print("TERRAIN %d pièces, %d triangles, %d Ko, erreur %d" % [_chunks.size(), total, FileAccess.get_file_as_bytes(TARGET).size() / 1024, problem])
	root.free()
