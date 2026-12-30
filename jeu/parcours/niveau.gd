# A level, built from its file (docs/developpeur/niveaux.md): the floor, the walls and the blocks, and what the rules need to know of them.
# The floor of a road is one single body without any joint. Where a road leaves another, both are cut out of one flat slab.
class_name Level
extends Node3D

const THICKNESS_M := 1.0
const WALL_HEIGHT_M := 0.8
const WALL_THICKNESS_M := 0.6
const EDGE_MATTER := "quartz"
const BORDER_WIDTH_M := 0.3
const BORDER_OUT_M := 0.01  # a drawn border comes out of the floor just enough to be seen
const BORDER_DOWN_M := 0.39
const LANE_M := 0.25  # where a road turns on a slope: wider pieces are twisted, and the ball jumps on them
const FORK_REACH_M := 40.0
const SAME_PLACE_M := 0.0005
const SMALLEST_OVERLAP_M2 := 0.0001
const STRAIGHT_M := 0.0001  # a corner of a slab nearer than this to the line between its neighbours is not one
const EDGE_PARTS := 4  # the edges of a road are the longest to build: one step for each part
const NEAR_EDGE_M := 2.0  # the side of a square of the ground, to find the edges near another
const TIDY_M := 1.3  # how far around a tangle the wall is made again
const SLIT_M := 0.1
const STEP_M := 0.35
const STEP_TURN := 0.6
const SLOPE_M := 1.0
const GAP_M := 0.02  # between two walls, half of a gap this wide is filled
const THINNEST_WALL_M := 0.4  # what is left thinner than this between two roads is cut off
const SMALLEST_HOLE_M2 := 1.0  # a smaller hole in a wall is filled
const SMALLEST_PIECE_M2 := 0.02
const ROUND_DOT := 0.85  # two sides of a wall that turn less than this look like one round side
const CELL_M := 8.0
const RELAY_REACH_M := 1.0
const RELAY_HEIGHT_M := 3.0
const BALL_RADIUS_M := 0.5
const MAST_RADIUS_M := 0.25
const MAST_HEIGHT_M := 8.0
const TOUCH_M := BALL_RADIUS_M + 0.5 + MAST_RADIUS_M  # from the middle of the ball to the middle of the mast: 0.5 m between them
const HELD_M := 3.0  # a ball that touched the mast stops nearer than this to it
const HELD_FROM_EDGE_M := 1.0
const SHORTEST_COURT_M := 8.0  # after the mast, for a ball that missed it
const LAWN: Material = preload("res://art/matieres/ile.tres")  # what is drawn with it, and flat enough, is lawn
const STEEPEST_LAWN_NORMAL := 0.6  # height of the normal of a face: under this it is the side of a ravine
const HIGHEST_LAWN_M := 100.0  # over the ball
const LEVEL_KEYS := ["nom", "numero", "decor", "note", "chemins", "blocs"]
const ROAD_KEYS := ["nom", "de", "vers", "note", "points"]
const BLOCK := {"pres_de": "", "chemin": "", "avance": 0.0, "cote": 0.0, "monte": 0.0, "tourne": 0.0, "taille": [], "matiere": "plastique", "note": ""}

## One body part of a matter, drawn or touched.
class Surface:
	var corners := PackedVector3Array()
	var normals := PackedVector3Array()

## The piece of a wall, or of a drawn border, along one quad of a road.
class Edge:
	var road: LevelRoad
	var i: int
	var side: float
	var is_wall: bool
	var corners: Array[Vector3] = []  # at the height of the floor: inner from, inner to, outer to, outer from
	var out_from: Vector3
	var out_to: Vector3
	var flat: PackedVector2Array
	var middle: Vector2
	var before: Edge  # the piece of the same kind that it goes on from, and the one that goes on from it
	var after: Edge
	var is_turned := false  # a border that closes against the end of a wall
	var is_tangled := false
	var is_grouped := false

## A block of stone, for the walls that touch it.
class Block:
	var flat: PackedVector2Array
	var reach: PackedVector2Array  # a wall against the block, almost touching it, is in here
	var top_m: float
	var matter: String
	var picture: MeshInstance3D

var number := 0
var roads: Array[LevelRoad] = []  # the first one is the main road
var forks: Array[Dictionary] = []  # for each other road: {from_m, to_m} on the main road
## {place, heading, half_m, way, at_m}. place: where to put the ball.
var start := {}
var finish := {}  # the foot of the mast
var relays: Array[Dictionary] = []
var box: AABB  # around all that is drawn of the roads
var problems := PackedStringArray()

# Only while it is built, see _forget_plan
var _drawn := {}  # matter -> Surface
var _solid := PackedVector3Array()
var _edges: Array[Edge] = []
var _near_edges := {}  # square of the ground -> edges in it
var _near_floors := {}  # square of the ground -> [road, number of the quad]
var _blocks: Array[Block] = []

var _cells := {}  # square of the ground -> slices of the roads near it
var _lawn: TriangleMesh  # null without an island
var _path := ""
var _steps: Array[Callable] = []  # what is left to build


func _ready() -> void:
	_find_lawn()
	for part in get_children():
		if part.has_method("bake_ground"):
			part.bake_ground(self)


## Never null. A level with problems is not built.
static func open(path: String) -> Level:
	var level := begin(path)
	while level.build_step():
		pass
	return level


## A level to build one step at a time, while something else is on the screen. The same as open(), once build_step() says that nothing is left.
static func begin(path: String) -> Level:
	var level := Level.new()
	level._path = path
	var json := JSON.new()
	if not FileAccess.file_exists(path):
		level.problems.append("le fichier n'existe pas")
	elif json.parse(FileAccess.get_file_as_string(path)) != OK:
		level.problems.append("ligne %d : %s" % [json.get_error_line() + 1, json.get_error_message()])
	elif json.data is not Dictionary:
		level.problems.append("le fichier doit commencer par une accolade")
	else:
		level._plan(json.data)
	return level


static func from_data(data: Dictionary) -> Level:
	var level := Level.new()
	level._plan(data)
	while level.build_step():
		pass
	return level


## False once the level is whole, or stopped by a problem.
func build_step() -> bool:
	if _steps and problems.is_empty():
		_steps.pop_front().call()
	if _steps and problems.is_empty():
		return true
	_steps.clear()
	for problem in problems:
		push_error("%s : %s" % [_path, problem] if _path else problem)
	return false


func _plan(data: Dictionary) -> void:
	_check_words(data, LEVEL_KEYS, "le niveau")
	var wanted: Variant = data.get("numero")
	if wanted is float and wanted >= 1.0 and wanted == floorf(wanted):
		number = int(wanted)
	else:
		problems.append("« numero » doit être un nombre entier, 1 ou plus, que nul autre niveau n'a : les temps sont gardés sous ce numéro")
	var decor: Variant = data.get("decor", "")
	if decor is not String or decor and not ResourceLoader.exists(decor):
		problems.append("« decor » : la scène « %s » n'existe pas" % decor)
		decor = ""
	for row: Dictionary in data.get("chemins", []):
		_check_words(row, ROAD_KEYS, "chemin « %s »" % row.get("nom", ""))
		_steps.append(_add_road.bind(row))
	if _steps.is_empty():
		problems.append("il faut au moins un chemin")
	_steps.append(_join_roads)
	_steps.append(_build_blocks.bind(data.get("blocs", [])))
	for i in data.get("chemins", []).size():
		_steps.append(_build_road.bind(i))
		for side: float in [-1.0, 1.0]:
			for part in EDGE_PARTS:
				_steps.append(_find_edges.bind(i, side, part))
	for part in EDGE_PARTS:
		_steps.append(_find_tangles.bind(part))
	_steps.append(_group_edges)
	for part in EDGE_PARTS:
		_steps.append(_add_edges.bind(part))
	_steps.append(_build_mast)
	_steps.append(_finish_bodies)
	_steps.append(_sort_in_cells)
	_steps.append(_add_decor.bind(decor))


func _join_roads() -> void:
	for i in range(1, roads.size()):
		for end: float in [0.0, 1.0]:
			_weld(roads[i], end == 0.0, forks[i - 1].from_m if end == 0.0 else forks[i - 1].to_m)
	_find_roles()


func _add_decor(decor: String) -> void:
	if decor:
		add_child(load(decor).instantiate())


func _check_words(row: Dictionary, words: Array, where: String) -> void:
	for key: String in row:
		if key not in words:
			problems.append("%s : mot inconnu « %s »" % [where, key])


## Another road begins and ends on the middle of the main one: two points are added for that.
func _add_road(row: Dictionary) -> void:
	var road_name: String = row.get("nom", "principal" if roads.is_empty() else "")
	if not road_name or roads.any(func(road: LevelRoad) -> bool: return road.name == road_name):
		problems.append("chemin « %s » : il faut un nom, et aucun autre chemin ne doit l'avoir" % road_name)
		return
	var rows: Array = row.get("points", []).duplicate()
	if roads:
		var ends: Array[float] = []
		for key: String in ["de", "vers"]:
			var i := roads[0].find_point(row.get(key, ""))
			if not row.get(key, "") or i < 0:
				problems.append("chemin « %s » : « %s » doit nommer un point du chemin principal" % [road_name, key])
				return
			ends.append(roads[0].points[i].at_m)
		if ends[0] >= ends[1]:
			problems.append("chemin « %s » : « de » doit être avant « vers » sur le chemin principal" % road_name)
			return
		if rows.is_empty():
			problems.append("chemin « %s » : il faut au moins 1 point" % road_name)
			return
		forks.append({"from_m": ends[0], "to_m": ends[1]})
		var first := {}
		for key: String in LevelRoad.KEPT:
			if key in rows[0]:
				first[key] = rows[0][key]
		var from := roads[0].get_place(ends[0])
		var to := roads[0].get_place(ends[1])
		first.en = [from.x, from.y, from.z]
		rows.push_front(first)
		rows.append({"en": [to.x, to.y, to.z]})
	var road := LevelRoad.new(road_name, rows)
	problems.append_array(road.problems)
	roads.append(road)


func _find_roles() -> void:
	for road in roads:
		for point in road.points:
			if not point.role:
				continue
			var slice := road.slices[road.find_slice(point.at_m)]
			var spot := {"place": slice.place + Vector3.UP * BALL_RADIUS_M, "heading": slice.get_heading(), "half_m": slice.half_m, "way": slice.way, "at_m": point.at_m}
			if point.role == "relais":
				relays.append(spot)
			elif road != roads[0]:
				problems.append("« %s » doit être sur le chemin principal" % point.role)
			elif start if point.role == "depart" else finish:
				problems.append("un seul point « %s » par niveau" % point.role)
			elif point.role == "depart":
				start = spot
			else:
				finish = spot
	if not start or not finish:
		problems.append("il faut un point « depart » et un point « arrivee »")
	elif start.at_m >= finish.at_m:
		problems.append("l'arrivée est avant le départ")
	else:
		_check_court()


## Around the mast the ball is held on a plain rectangle. After it, a ball that missed it needs room to come back.
func _check_court() -> void:
	var reach_m := HELD_M + HELD_FROM_EDGE_M
	var is_plain: bool = finish.at_m >= reach_m and roads[0].points[-1].at_m - finish.at_m >= SHORTEST_COURT_M
	for slice in roads[0].slices.slice(0, -1):
		if slice.at_m >= finish.at_m - reach_m:
			is_plain = is_plain and slice.has_floor and slice.way.is_equal_approx(finish.way) and is_equal_approx(slice.place.y, finish.place.y - BALL_RADIUS_M) and slice.half_m >= minf(finish.half_m, reach_m) - SAME_PLACE_M
	if not is_plain:
		problems.append("autour de l'arrivée, il faut du sol plat, tout droit, sans trou et sans rétrécir : %.0f m avant le mât et %.0f m après, au moins" % [reach_m, SHORTEST_COURT_M])
	if finish.half_m < TOUCH_M + HELD_FROM_EDGE_M:
		problems.append("à l'arrivée, le sol doit avoir au moins %.1f m de large" % (2.0 * (TOUCH_M + HELD_FROM_EDGE_M)))


# --- For the rules and for the robot

## The ball is lost when it is too low, each part of the road has its own depth, or when it touches the lawn of the island.
func is_fallen(place: Vector3) -> bool:
	var slice := _find_nearest(place)
	return place.y - BALL_RADIUS_M < slice.place.y - slice.point.chute or is_in_lawn(place)


## The lawn is higher than the bottom of the ball. It has no contact: this only looks at its picture.
func is_in_lawn(place: Vector3) -> bool:
	return _lawn != null and not _lawn.intersect_segment(place + Vector3.DOWN * BALL_RADIUS_M, place + Vector3.UP * HIGHEST_LAWN_M).is_empty()


## Read from what is drawn, so that it follows the ground whenever the artist makes it again.
func _find_lawn() -> void:
	var faces := PackedVector3Array()
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count() if part.mesh else 0:
			if part.get_active_material(surface) != LAWN:
				continue
			var arrays := part.mesh.surface_get_arrays(surface)
			var corners: PackedVector3Array = part.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(corners.size()))
			for i in range(0, order.size(), 3):
				var a := corners[order[i]]
				var b := corners[order[i + 1]]
				var c := corners[order[i + 2]]
				if (c - a).cross(b - a).normalized().y > STEEPEST_LAWN_NORMAL:
					faces.append_array([a, b, c])
	if faces:
		_lawn = TriangleMesh.new()
		_lawn.create_from_faces(faces)


## The relay that the ball is crossing now, or else an empty one.
func find_relay(place: Vector3) -> Dictionary:
	for relay in relays:
		var gap: Vector3 = place - relay.place
		if absf(gap.dot(relay.way)) < RELAY_REACH_M and absf(gap.y) < RELAY_HEIGHT_M and absf(gap.dot(relay.way.cross(Vector3.UP))) < relay.half_m:
			return relay
	return {}


## The ball touches the mast, on the floor or in the air.
func is_finished(place: Vector3) -> bool:
	var foot: Vector3 = finish.place + Vector3.DOWN * BALL_RADIUS_M
	return Geometry3D.get_closest_point_to_segment(place, foot, foot + Vector3.UP * MAST_HEIGHT_M).distance_to(place) < TOUCH_M


## The speed of a ball that touched the mast, slowed so that it stops near it and on the floor, whichever way it goes.
func hold(place: Vector3, speed: Vector3, delta: float) -> Vector3:
	var gap: Vector3 = place - finish.place
	var right: Vector3 = finish.way.cross(Vector3.UP)
	var side_m := minf(HELD_M, finish.half_m - HELD_FROM_EDGE_M)
	var along := _slow(speed.dot(finish.way), gap.dot(finish.way), -HELD_M, HELD_M, delta)
	var aside := _slow(speed.dot(right), gap.dot(right), -side_m, side_m, delta)
	return finish.way * along + right * aside + Vector3.UP * speed.y


## Always the same braking, just enough to stop at the end of the room that is left.
func _slow(speed: float, at_m: float, from_m: float, to_m: float, delta: float) -> float:
	var room := maxf(to_m - at_m if speed > 0.0 else at_m - from_m, 0.0)
	var slowed := absf(speed) - speed * speed / (2.0 * maxf(room, 0.001)) * delta
	return signf(speed) * clampf(slowed, 0.0, room / delta)


## The matter of the floor of a road at this place.
func get_matter(place: Vector3) -> String:
	return _find_nearest(place).matter


## The way from the start to the finish, by the main road or through another one: places of the middle of the ball.
func get_points(through := "", step_m := 2.0) -> Array[Vector3]:
	if not through or through == roads[0].name:
		return _get_places(roads[0], start.at_m, finish.at_m, step_m)
	var i := roads.find_custom(func(road: LevelRoad) -> bool: return road.name == through)
	var places := _get_places(roads[0], start.at_m, forks[i - 1].from_m, step_m)
	places.append_array(_get_places(roads[i], 0.0, roads[i].points[-1].at_m, step_m).slice(1))
	places.append_array(_get_places(roads[0], forks[i - 1].to_m, finish.at_m, step_m).slice(1))
	return places


## The main road when no other has this name.
func find_road(road_name: String) -> LevelRoad:
	var found := roads[0]
	for road in roads:
		if road.name == road_name:
			found = road
	return found


func _get_places(road: LevelRoad, from_m: float, to_m: float, step_m: float) -> Array[Vector3]:
	var places: Array[Vector3] = []
	var count := maxi(1, roundi((to_m - from_m) / step_m))
	for i in count + 1:
		places.append(road.get_place(lerpf(from_m, to_m, float(i) / count)) + Vector3.UP * BALL_RADIUS_M)
	return places


func _sort_in_cells() -> void:
	for road in roads:
		for slice in road.slices:
			var cell := _get_cell(slice.place)
			for x in range(-1, 2):
				for z in range(-1, 2):
					_cells.get_or_add(cell + Vector2i(x, z), []).append(slice)


func _get_cell(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / CELL_M), floori(place.z / CELL_M))


func _find_nearest(place: Vector3) -> LevelRoad.Slice:
	var near: Array = _cells.get(_get_cell(place), [])
	if near.is_empty():
		for road in roads:
			near.append_array(road.slices)
	var best: LevelRoad.Slice
	var smallest := INF
	for slice: LevelRoad.Slice in near:
		var gap := slice.place.distance_squared_to(place)
		if gap < smallest:
			smallest = gap
			best = slice
	return best


# --- Forks

## Cuts the end of a road and the piece of the main road under it out of one slab: the ball meets no joint there.
func _weld(road: LevelRoad, is_first_end: bool, main_m: float) -> void:
	var main := roads[0]
	var end := 0 if is_first_end else road.slices.size() - 2
	if not road.slices[end].has_floor:
		return  # it is reached by a jump
	var where := "chemin « %s », %s" % [road.name, "au début" if is_first_end else "à la fin"]
	var low := main.find_slice(main_m - FORK_REACH_M)
	var high := mini(main.find_slice(main_m + FORK_REACH_M), main.slices.size() - 2)
	var around := _get_outline(main, low, high)
	var last := end
	while _overlap(_get_outline(road, last, last), around):
		var next := last + (1 if is_first_end else -1)
		if next < 0 or next > road.slices.size() - 2 or not road.slices[next].has_floor:
			break
		last = next
	var first_of_road := mini(end, last)
	var last_of_road := maxi(end, last)
	var branch := _get_outline(road, first_of_road, last_of_road)
	var touched: Array[int] = []
	for i in range(low, high + 1):
		if _overlap(_get_outline(main, i, i), branch):
			touched.append(i)
	if touched.is_empty():
		problems.append("%s : il doit toucher le chemin principal" % where)
		return
	var first_quad: int = touched[0]
	var last_quad: int = touched[-1]
	var pieces := [[main, first_quad, last_quad], [road, first_of_road, last_of_road]]
	var height := main.get_place(main_m).y
	for piece: Array in pieces:
		for i in range(piece[1], piece[2] + 2):
			var slice: LevelRoad.Slice = piece[0].slices[i]
			if absf(slice.place.y - height) > SAME_PLACE_M:
				problems.append("%s : la jonction doit être plate, le chemin « %s » monte ou descend à %.1f m de son début. Plat voulu : de %.1f à %.1f m du chemin principal, et %.1f m de l'autre" % [
					where, piece[0].name, slice.at_m, main.slices[first_quad].at_m, main.slices[last_quad + 1].at_m, absf(road.slices[last].at_m - road.slices[end].at_m)])
				return
			if i <= piece[2] and (slice.is_welded or not slice.has_floor):
				problems.append("%s : un trou ou une autre jonction est trop près" % where)
				return
	var outlines := Geometry2D.merge_polygons(_get_outline(main, first_quad, last_quad), branch)
	if outlines.size() != 1:
		problems.append("%s : les deux chemins laissent un trou entre eux, les écarter plus vite" % where)
		return
	var matter := main.slices[main.find_slice(main_m)].matter
	var known: Array[Vector3] = []
	var open_ends: Array[Array] = []  # where the floor goes on after the slab
	for piece: Array in pieces:
		for i in range(piece[1], piece[2] + 2):
			var slice: LevelRoad.Slice = piece[0].slices[i]
			known.append(slice.get_corner(-1.0))
			known.append(slice.get_corner(1.0))
			if i <= piece[2]:
				slice.is_welded = true
				slice.matter = matter
		for i: int in [piece[1], piece[2] + 1]:
			var beyond: int = i - 1 if i == piece[1] else i
			if beyond >= 0 and piece[0].slices[beyond].has_floor:
				open_ends.append([piece[0].slices[i].get_corner(-1.0), piece[0].slices[i].get_corner(1.0)])
	_add_slab(outlines[0], height, known, open_ends, matter)


func _get_outline(road: LevelRoad, first: int, last: int) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in range(first, last + 2):
		outline.append(_flatten(road.slices[i].get_corner(-1.0)))
	for i in range(last + 1, first - 1, -1):
		outline.append(_flatten(road.slices[i].get_corner(1.0)))
	return outline


func _overlap(one: PackedVector2Array, other: PackedVector2Array) -> bool:
	var area := 0.0
	for polygon in Geometry2D.intersect_polygons(one, other):
		for i in polygon.size():
			area += polygon[i].cross(polygon[(i + 1) % polygon.size()]) / 2.0
	return absf(area) > SMALLEST_OVERLAP_M2


func _add_slab(outline: PackedVector2Array, height: float, known: Array[Vector3], open_ends: Array[Array], matter: String) -> void:
	var corners: Array[Vector3] = []
	for flat in outline:
		var corner := Vector3(flat.x, height, flat.y)
		for place in known:  # the slab must share its corners with the floor that follows
			if place.distance_to(corner) < SAME_PLACE_M:
				corner = place
		corners.append(corner)
	for line in open_ends:  # in line with the edge of the other road, such a corner was lost
		for place: Vector3 in line:
			for i in corners.size():
				if place not in corners and _is_between(place, corners[i], corners[(i + 1) % corners.size()]):
					corners.insert(i + 1, place)
	var i_corner := 0
	while i_corner < corners.size():  # useless corners make triangles so thin that the ball jumps on them
		var corner := corners[i_corner]
		if _is_between(corner, corners[i_corner - 1], corners[(i_corner + 1) % corners.size()]) and not open_ends.any(func(line: Array) -> bool: return corner in line):
			corners.remove_at(i_corner)
		else:
			i_corner += 1
	outline = PackedVector2Array(corners.map(_flatten))
	var down := Vector3.DOWN * THICKNESS_M
	var triangles := Geometry2D.triangulate_polygon(outline)
	for i in range(0, triangles.size(), 3):
		var three: Array[Vector3] = [corners[triangles[i]], corners[triangles[i + 1]], corners[triangles[i + 2]]]
		_add_triangle(matter, three, [Vector3.UP, Vector3.UP, Vector3.UP])
		_add_triangle(matter, [three[0] + down, three[1] + down, three[2] + down], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN])
	var side := -1.0 if Geometry2D.is_polygon_clockwise(outline) else 1.0
	for i in corners.size():
		var a := corners[i]
		var b := corners[(i + 1) % corners.size()]
		if open_ends.any(func(line: Array) -> bool: return a in line and b in line):
			continue
		var out := (b - a).normalized().cross(Vector3.UP) * side
		_add_quad(matter, [a, b, b + down, a + down], out, out)


func _is_between(place: Vector3, one: Vector3, other: Vector3) -> bool:
	return Geometry3D.get_closest_point_to_segment(place, one, other).distance_to(place) < STRAIGHT_M


# --- Shapes

## normals: which way each corner faces. The triangle is turned so that its front is there too.
func _add_triangle(matter: String, corners: Array[Vector3], normals: Array[Vector3], is_solid := true, is_drawn := true) -> void:
	var order: Array[int] = [0, 1, 2]
	if (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(normals[0] + normals[1] + normals[2]) < 0.0:
		order = [0, 2, 1]
	var skin: Surface = _drawn.get_or_add(matter, Surface.new()) if is_drawn else null
	for i in order:
		if skin:
			skin.corners.append(corners[i])
			skin.normals.append(normals[i])
		if is_solid:
			_solid.append(corners[i])


## corners: around the quad. The first and the last one face normal_from, the two others normal_to.
func _add_quad(matter: String, corners: Array[Vector3], normal_from: Vector3, normal_to: Vector3, is_solid := true, is_drawn := true) -> void:
	_add_triangle(matter, [corners[0], corners[1], corners[2]], [normal_from, normal_to, normal_to], is_solid, is_drawn)
	_add_triangle(matter, [corners[0], corners[2], corners[3]], [normal_from, normal_to, normal_from], is_solid, is_drawn)


func _build_road(i_road: int) -> void:
	var road := roads[i_road]
	var lanes := _count_lanes(road)
	for i in road.slices.size() - 1:
		var from := road.slices[i]
		var to := road.slices[i + 1]
		if not from.has_floor or from.is_welded:
			continue
		_add_floor(from, to, lanes[i], lanes[i + 1])
		if i == 0 or not road.slices[i - 1].has_floor:
			_add_floor_end(from, -from.way, from.matter)
		if not to.has_floor:
			_add_floor_end(to, from.way, from.matter)


## In how many lanes the floor is cut across, at each slice. Two quads must cut the edge between them in the same way.
func _count_lanes(road: LevelRoad) -> Array[int]:
	var lanes: Array[int] = []
	lanes.resize(road.slices.size())
	lanes.fill(1)
	for i in road.slices.size() - 1:
		var from := road.slices[i]
		var to := road.slices[i + 1]
		if not from.way.is_equal_approx(to.way) and absf(to.place.y - from.place.y) > SAME_PLACE_M:
			for k: int in [i, i + 1]:
				lanes[k] = ceili(2.0 * road.slices[k].half_m / LANE_M)
	for i in road.slices.size():
		if road.slices[i].is_welded or road.slices[i - 1].is_welded:
			lanes[i] = 1
	return lanes


func _add_floor(from: LevelRoad.Slice, to: LevelRoad.Slice, lanes_from: int, lanes_to: int) -> void:
	var up_from := _get_up(from, from)
	var up_to := _get_up(to, from)
	var a := 0
	var b := 0
	while a < lanes_from or b < lanes_to:
		var left := _get_lane(from, a, lanes_from)
		var ahead := _get_lane(to, b, lanes_to)
		if b == lanes_to or (a < lanes_from and float(a + 1) / lanes_from < float(b + 1) / lanes_to):
			a += 1
			_add_triangle(from.matter, [left, ahead, _get_lane(from, a, lanes_from)], [up_from, up_to, up_from])
		else:
			b += 1
			_add_triangle(from.matter, [left, ahead, _get_lane(to, b, lanes_to)], [up_from, up_to, up_to])
	_add_quad(from.matter, [from.get_corner(-1.0, 0.0, -THICKNESS_M), to.get_corner(-1.0, 0.0, -THICKNESS_M), to.get_corner(1.0, 0.0, -THICKNESS_M), from.get_corner(1.0, 0.0, -THICKNESS_M)], -up_from, -up_to)
	for side: float in [-1.0, 1.0]:
		_add_quad(from.matter, [from.get_corner(side), to.get_corner(side), to.get_corner(side, 0.0, -THICKNESS_M), from.get_corner(side, 0.0, -THICKNESS_M)], from.right * side, to.right * side)


func _get_lane(slice: LevelRoad.Slice, lane: int, lanes: int) -> Vector3:
	return slice.get_corner(1.0) if lane == lanes else slice.get_corner(-1.0) + slice.right * slice.half_m * 2.0 * lane / lanes


## The slope after a point belongs to the floor after it: at the edge of a hole, the floor before it keeps its own.
func _get_up(slice: LevelRoad.Slice, floor_of: LevelRoad.Slice) -> Vector3:
	var slope := slice.slope if slice.point == floor_of.point or slice.point.bend_m > 0.0 else floor_of.slope
	return (Vector3.UP - slice.way * slope).normalized()


func _add_floor_end(slice: LevelRoad.Slice, out: Vector3, matter: String) -> void:
	_add_quad(matter, [slice.get_corner(-1.0), slice.get_corner(1.0), slice.get_corner(1.0, 0.0, -THICKNESS_M), slice.get_corner(-1.0, 0.0, -THICKNESS_M)], out, out)


# --- Walls and drawn borders

## The pieces of one side. A piece that meets another road, another wall or a block is tangled: these are built together, in one go.
func _find_edges(i_road: int, side: float, part: int) -> void:
	var road := roads[i_road]
	var count := road.slices.size() - 1
	if side < 0.0 and part == 0:
		for i in count:
			if road.slices[i].has_floor:
				_near_floors.get_or_add(_get_cell(road.slices[i].place), []).append([road, i])
	for i in range(count * part / EDGE_PARTS, count * (part + 1) / EDGE_PARTS):
		var from := road.slices[i]
		var kind := _get_kind(road, i, side)
		if kind == "rien":
			continue
		var edge := Edge.new()
		edge.road = road
		edge.i = i
		edge.side = side
		edge.is_wall = kind == "mur"
		edge.out_from = _get_out(road, i, side)
		edge.out_to = _get_out(road, i + 1, side)
		var inner := 0.0 if edge.is_wall else -BORDER_WIDTH_M
		var outer := WALL_THICKNESS_M if edge.is_wall else BORDER_OUT_M
		var here := from.get_corner(side)
		var there := road.slices[i + 1].get_corner(side)
		edge.corners = [here + edge.out_from * inner, there + edge.out_to * inner, there + edge.out_to * outer, here + edge.out_from * outer]
		edge.flat = PackedVector2Array(edge.corners.map(_flatten))
		if not edge.is_wall and (_get_kind(road, i - 1, side) == "mur" or _get_kind(road, i + 1, side) == "mur"):  # it turns, to close against the end of the wall
			edge.is_tangled = true
			edge.is_turned = true
			edge.flat[2] = _flatten(there + edge.out_to * WALL_THICKNESS_M)
			edge.flat[3] = _flatten(here + edge.out_from * WALL_THICKNESS_M)
		edge.middle = (edge.flat[0] + edge.flat[1] + edge.flat[2] + edge.flat[3]) / 4.0
		var crossing: Variant = Geometry2D.segment_intersects_segment(edge.flat[0], edge.flat[3], edge.flat[1], edge.flat[2])
		if crossing:  # in a turn tighter than the wall is thick
			edge.is_tangled = true
			edge.flat = PackedVector2Array([edge.flat[0], edge.flat[1], crossing])
		if Geometry2D.is_polygon_clockwise(edge.flat):
			edge.flat.reverse()
		edge.is_tangled = edge.is_tangled or _is_on_other_floor(road, i, side, edge.is_wall)
		var last: Edge = _edges.back() if _edges else null
		if last and last.road == road and last.i == i - 1 and last.side == side and last.is_wall == edge.is_wall:
			edge.before = last
			last.after = edge
		_edges.append(edge)
		_near_edges.get_or_add(Vector2i((edge.middle / NEAR_EDGE_M).floor()), []).append(edge)


func _get_kind(road: LevelRoad, i: int, side: float) -> String:
	if i < 0 or i >= road.slices.size() - 1 or not road.slices[i].has_floor:
		return "rien"
	return road.slices[i].point["gauche" if side < 0.0 else "droite"]


func _flatten(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


## Flat, away from the road: a wall drawn along it is as thick everywhere, also where the road gets wider.
func _get_out(road: LevelRoad, i: int, side: float) -> Vector3:
	var right := road.slices[i].right * side
	var before := _get_facing(road, i - 1, side) if i > 0 and road.slices[i - 1].has_floor else Vector3.ZERO
	var after := _get_facing(road, i, side) if i < road.slices.size() - 1 and road.slices[i].has_floor else Vector3.ZERO
	if before and after:
		return (before + after) / maxf(1.0 + before.dot(after), 0.5)
	return right / maxf(right.dot(before + after), 0.5)  # at the edge of a hole, in line with the floor


func _get_facing(road: LevelRoad, quad: int, side: float) -> Vector3:
	var from := road.slices[quad]
	var along := road.slices[quad + 1].get_corner(side) - from.get_corner(side)
	along.y = 0.0
	return along.normalized().cross(Vector3.UP) * side if along.dot(from.way) > SAME_PLACE_M else from.right * side


func _find_tangles(part: int) -> void:
	for n in range(_edges.size() * part / EDGE_PARTS, _edges.size() * (part + 1) / EDGE_PARTS):
		var edge := _edges[n]
		if edge.is_tangled:
			continue
		if edge.is_wall:
			edge.is_tangled = _blocks.any(func(block: Block) -> bool: return _is_high_enough(block, edge) and _overlap(block.reach, edge.flat))
		for other in _get_edges_near(edge):
			var is_next := other.road == edge.road and other.side == edge.side and absi(other.i - edge.i) < 4
			if not edge.is_tangled and not is_next and _overlap(edge.flat, other.flat):
				edge.is_tangled = true


func _is_high_enough(block: Block, edge: Edge) -> bool:
	return absf(edge.corners[0].y + WALL_HEIGHT_M - block.top_m) < THICKNESS_M


## Of the same kind and at about the same height.
func _get_edges_near(edge: Edge) -> Array[Edge]:
	var found: Array[Edge] = []
	var cell := Vector2i((edge.middle / NEAR_EDGE_M).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for other: Edge in _near_edges.get(cell + Vector2i(x, y), []):
				if other != edge and other.is_wall == edge.is_wall and other.middle.distance_squared_to(edge.middle) < 1.44 and absf(other.corners[0].y - edge.corners[0].y) < THICKNESS_M:
					found.append(other)
	return found


## Each tangle with a little of the plain wall around it. One step builds one group.
func _group_edges() -> void:
	for edge in _edges.filter(func(one: Edge) -> bool: return one.is_tangled):
		for way: String in ["before", "after"]:
			var next: Edge = edge.get(way)
			while next and not next.is_tangled and next.middle.distance_to(edge.middle) < TIDY_M:
				next.is_grouped = true
				next = next.get(way)
		edge.is_grouped = true
	var groups: Array[Callable] = []
	var seen := {}
	for first in _edges:
		if not first.is_grouped or first in seen:
			continue
		var group: Array[Edge] = [first]
		seen[first] = true
		var next := 0
		while next < group.size():
			var edge := group[next]
			next += 1
			var linked := _get_edges_near(edge).filter(func(other: Edge) -> bool: return other.is_grouped and other not in seen and _overlap(edge.flat, other.flat))
			linked.append_array([edge.before, edge.after].filter(func(other: Edge) -> bool: return other and other.is_grouped and other not in seen))
			for other: Edge in linked:
				if other not in seen:
					seen[other] = true
					group.append(other)
		groups.append(_add_group.bind(group))
	_steps = groups + _steps


## The plain pieces.
func _add_edges(part: int) -> void:
	for n in range(_edges.size() * part / EDGE_PARTS, _edges.size() * (part + 1) / EDGE_PARTS):
		var edge := _edges[n]
		if edge.is_grouped:
			continue
		if not edge.is_wall or (edge.before and edge.after):
			_add_piece(edge, edge.is_wall, true)
		else:
			_add_piece(edge, true, false)
			_add_piece(edge, false, true)


## Where a wall ends at a hole, its outer foot is drawn no lower than the floor: the earth, a little narrower, would let a thread of stone show.
func _add_piece(edge: Edge, is_solid: bool, is_drawn: bool) -> void:
	var section := _get_section(edge.is_wall)
	var here: Array[Vector3] = []
	var there: Array[Vector3] = []
	for corner in section:
		var is_inner := corner.x == section[0].x
		here.append(edge.corners[0 if is_inner else 3] + Vector3.UP * corner.y)
		there.append(edge.corners[1 if is_inner else 2] + Vector3.UP * corner.y)
	if edge.is_wall and not is_solid:
		if not edge.before:
			here[3] = edge.corners[3] + Vector3.DOWN * GAP_M
		if not edge.after:
			there[3] = edge.corners[2] + Vector3.DOWN * GAP_M
	var facing: Array[Vector2] = [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP]  # Vector2.DOWN is y + 1: up here
	for k in 4:
		var next := (k + 1) % 4
		var out_from := edge.out_from.normalized() * facing[k].x + Vector3.UP * facing[k].y
		var out_to := edge.out_to.normalized() * facing[k].x + Vector3.UP * facing[k].y
		_add_quad(EDGE_MATTER, [here[k], there[k], there[next], here[next]], out_from, out_to, is_solid, is_drawn)
	var slices := edge.road.slices
	if not edge.before:
		_add_quad(EDGE_MATTER, here, -slices[edge.i].way, -slices[edge.i].way, is_solid, is_drawn)
	if not edge.after:
		_add_quad(EDGE_MATTER, there, slices[edge.i + 1].way, slices[edge.i + 1].way, is_solid, is_drawn)


# --- Tangled walls and borders: one single shape, seen from above, then raised

func _add_group(group: Array[Edge]) -> void:
	var known := PackedVector2Array()
	var fixed := {}  # corners shared with what is around: seen from above -> their place
	var seams: Array[Array] = []  # where a plain piece goes on: no side there
	for edge in group:
		known.append_array(edge.corners.map(_flatten))
		for ends: Array in [[edge.before, 0, 3], [edge.after, 1, 2]]:
			if ends[0] and not ends[0].is_grouped:
				var seam: Array = [edge.corners[ends[1]], edge.corners[ends[2]]]
				seams.append(seam.map(_flatten))
				for place: Vector3 in seam:
					fixed[_flatten(place)] = place
	var floors := _get_floors_near(group)
	var holes: Array[PackedVector2Array] = []
	if not group[0].is_wall:
		var inside: Array[PackedVector2Array] = []
		for outline in _unite(floors.map(func(one: Array) -> PackedVector2Array: return one[0]), []):
			inside.append_array(Geometry2D.offset_polygon(outline, -BORDER_WIDTH_M, Geometry2D.JOIN_MITER))
		var strips := _cut(_close(_unite(group.map(func(edge: Edge) -> PackedVector2Array: return edge.flat), holes), SLIT_M), inside)
		_raise(_resize(_resize(strips, -GAP_M), GAP_M), holes, group, known, fixed, seams, true, false)
		var turned := group.filter(func(edge: Edge) -> bool: return edge.is_turned)
		if turned:  # under the turn, down to the foot of the wall: else the end of the wall hangs over the hole
			var feet := _cut(turned.map(func(edge: Edge) -> PackedVector2Array: return edge.flat), floors.map(func(one: Array) -> PackedVector2Array: return one[0]))
			_raise(_resize(_resize(feet, -GAP_M), GAP_M), [], group, known, fixed, [], true, false, -BORDER_DOWN_M, -THICKNESS_M)
		return
	var free: Array[PackedVector2Array] = []
	for edge in group:
		var around := _get_rect(edge.flat)
		free.append_array(_cut([edge.flat], floors.filter(func(one: Array) -> bool: return absf(one[1] - edge.corners[0].y) < THICKNESS_M and around.intersects(one[2], true)).map(func(one: Array) -> PackedVector2Array: return one[0])))
	var walls := _resize(_resize(_close(_unite(free, holes), SLIT_M), -THINNEST_WALL_M / 2.0), THINNEST_WALL_M / 2.0)
	for i in walls.size():
		walls[i] = _smooth(walls[i], fixed)
	var drawn := walls
	for block in _blocks:
		if not group.any(func(edge: Edge) -> bool: return _is_high_enough(block, edge) and _overlap(block.reach, edge.flat)):
			continue
		var top_m := _get_height(block.flat[0], group) + WALL_HEIGHT_M
		if block.matter == EDGE_MATTER and absf(block.top_m - top_m) < GAP_M:  # one stone with the wall
			drawn = _close(_unite(drawn + [block.flat], holes), GAP_M)
			known.append_array(block.flat)
			for corner in block.flat:
				fixed[corner] = Vector3(corner.x, block.top_m - WALL_HEIGHT_M, corner.y)
			block.picture.hide()
		elif block.top_m > top_m - GAP_M:  # the wall stops against it
			drawn = _cut(_close(_unite(drawn + [block.flat], holes), GAP_M), [block.flat])
	_raise(walls, holes, group, known, fixed, seams, drawn == walls, true)
	if drawn != walls:
		_raise(drawn, holes, group, known, fixed, seams, true, false)


## The floors that these edges could stand on: [outline, height].
func _get_floors_near(group: Array[Edge]) -> Array:
	var cells := {}
	for edge in group:
		var cell := _get_cell(edge.corners[0])
		for x in range(-1, 2):
			for y in range(-1, 2):
				cells[cell + Vector2i(x, y)] = true
	var floors: Array = []
	for cell: Vector2i in cells:
		for one: Array in _near_floors.get(cell, []):
			var road: LevelRoad = one[0]
			var slice := road.slices[one[1]]
			if group.any(func(edge: Edge) -> bool: return slice.place.distance_to(edge.corners[0]) < slice.half_m + 2.0 and absf(slice.place.y - edge.corners[0].y) < THICKNESS_M):
				var outline := _get_outline(road, one[1], one[1])
				floors.append([outline, slice.place.y, _get_rect(outline)])
	return floors


func _get_rect(outline: PackedVector2Array) -> Rect2:
	var rect := Rect2(outline[0], Vector2.ZERO)
	for corner in outline:
		rect = rect.expand(corner)
	return rect


## The outlines of the pieces together. What they surround is filled if it is small, else added to the holes.
func _unite(pieces: Array, holes: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var outers: Array[PackedVector2Array] = []
	var inside: Array[PackedVector2Array] = []
	for piece: PackedVector2Array in pieces:
		inside = _cut(inside, [piece])
		var whole := piece
		for i in range(outers.size() - 1, -1, -1):
			var merged := Geometry2D.merge_polygons(outers[i], whole)
			var outside := merged.filter(_is_outer)
			if outside.size() == 1:
				whole = outside[0]
				outers.remove_at(i)
				for one in merged:
					if not _is_outer(one):
						one.reverse()
						inside.append(one)
		outers.append(whole)
	holes.append_array(inside.filter(func(hole: PackedVector2Array) -> bool: return _get_area(hole) > SMALLEST_HOLE_M2))
	return outers


## What is left of the pieces without the others.
func _cut(pieces: Array, others: Array) -> Array[PackedVector2Array]:
	var left: Array[PackedVector2Array] = []
	left.assign(pieces)
	for other: PackedVector2Array in others:
		var next: Array[PackedVector2Array] = []
		for piece in left:
			next.append_array(Geometry2D.clip_polygons(piece, other).filter(_is_outer))
		left = next
	return left


## Without the slits thinner than twice this.
func _close(pieces: Array[PackedVector2Array], by_m: float) -> Array[PackedVector2Array]:
	return _resize(_unite(_resize(pieces, by_m), []), -by_m)


## Where one wall goes on from another a little aside, there is a step: a slope of stone fills it, SLOPE_M long.
func _smooth(outline: PackedVector2Array, fixed: Dictionary) -> PackedVector2Array:
	var ring := Array(outline)
	var i := 0
	while i < ring.size():
		var count := ring.size()
		var here := _get_turn(ring, i)
		var there := _get_turn(ring, (i + 1) % count)
		if ring[i].distance_to(ring[(i + 1) % count]) > STEP_M or signf(here) == signf(there) or minf(absf(here), absf(there)) < STEP_TURN or ring[i] in fixed or ring[(i + 1) % count] in fixed:
			i += 1
			continue
		var way := -1 if here < 0.0 else 1  # away from the step, from its inner corner
		var from := i if here < 0.0 else (i + 1) % count
		var left_m := SLOPE_M
		var removed: Array = [ring[from]]
		var last: Vector2 = ring[from]
		var end: Vector2 = last
		for n in range(1, count - 3):
			var at := posmod(from + way * n, count)
			var next: Vector2 = ring[at]
			var long := last.distance_to(next)
			end = last.move_toward(next, left_m)
			if long >= left_m or next in fixed or absf(_get_turn(ring, at)) > STEP_TURN:
				break
			left_m -= long
			removed.append(next)
			last = next
		ring[from] = end
		for corner: Vector2 in removed:
			ring.erase(corner)
		i = 0
	return PackedVector2Array(ring)


## How much the outline turns at this corner: more than 0 where the shape points out.
func _get_turn(ring: Array, i: int) -> float:
	var here: Vector2 = ring[i]
	return (here - ring[i - 1]).angle_to(ring[(i + 1) % ring.size()] - here)


func _resize(pieces: Array[PackedVector2Array], by_m: float) -> Array[PackedVector2Array]:
	var sized: Array[PackedVector2Array] = []
	for piece in pieces:
		sized.append_array(Geometry2D.offset_polygon(piece, by_m, Geometry2D.JOIN_MITER).filter(_is_outer))
	return sized


func _is_outer(outline: PackedVector2Array) -> bool:
	return not Geometry2D.is_polygon_clockwise(outline)


func _get_area(outline: PackedVector2Array) -> float:
	var area := 0.0
	for i in outline.size():
		area += outline[i].cross(outline[(i + 1) % outline.size()]) / 2.0
	return absf(area)


## The height of the floor at the foot of these edges: where two of them meet, the higher one.
func _get_height(flat: Vector2, group: Array[Edge]) -> float:
	var height := -INF
	var nearest := INF
	for edge in group:
		var gap := 0.0
		if not Geometry2D.is_point_in_polygon(flat, edge.flat):
			gap = INF
			for i in edge.flat.size():
				gap = minf(gap, Geometry2D.get_closest_point_to_segment(flat, edge.flat[i], edge.flat[(i + 1) % edge.flat.size()]).distance_to(flat))
		gap = 0.0 if gap < GAP_M / 2.0 else gap
		if gap > nearest:
			continue
		var from := _flatten(edge.corners[0])
		var along := _flatten(edge.corners[1]) - from
		var here := lerpf(edge.corners[0].y, edge.corners[1].y, clampf((flat - from).dot(along) / maxf(along.length_squared(), 0.000001), 0.0, 1.0))
		height = maxf(height, here) if gap == nearest else here
		nearest = gap
	return height


## A shape with a hole cannot be cut into triangles: it is parted in two, on a line through the hole.
func _raise(shapes: Array[PackedVector2Array], holes: Array[PackedVector2Array], group: Array[Edge], known: PackedVector2Array, fixed: Dictionary, seams: Array[Array], is_drawn: bool, is_solid: bool, top_m := INF, bottom_m := INF) -> void:
	var lines: Array[float] = []
	for hole in holes:
		var x := (hole[0].x + hole[hole.size() / 2].x) / 2.0
		var parts: Array[PackedVector2Array] = []
		for shape in shapes:
			for way: float in [-1.0, 1.0]:
				var far := Vector2(x + 1000.0 * way, hole[0].y)
				var half := PackedVector2Array([Vector2(x, far.y - 1000.0), far + Vector2.UP * 1000.0, far + Vector2.DOWN * 1000.0, Vector2(x, far.y + 1000.0)])
				parts.append_array(_cut(Geometry2D.intersect_polygons(shape, half).filter(_is_outer), [hole]))
		shapes = parts
		lines.append(x)
	var section := _get_section(group[0].is_wall)
	var top := Vector3.UP * (section[1].y if top_m == INF else top_m)
	var bottom := Vector3.UP * (section[0].y if bottom_m == INF else bottom_m)
	for shape in shapes:
		if _get_area(shape) < SMALLEST_PIECE_M2:
			continue
		var ring := _find_corners(shape, group, known, fixed)
		var flat := PackedVector2Array(ring.map(_flatten))
		var triangles := Geometry2D.triangulate_polygon(flat)
		if triangles.is_empty():
			push_error("un mur ne se ferme pas vers %s" % flat[0])
		for i in range(0, triangles.size(), 3):
			var three := [ring[triangles[i]], ring[triangles[i + 1]], ring[triangles[i + 2]]]
			_add_triangle(EDGE_MATTER, [three[0] + top, three[1] + top, three[2] + top], [Vector3.UP, Vector3.UP, Vector3.UP], is_solid, is_drawn)
			_add_triangle(EDGE_MATTER, [three[0] + bottom, three[1] + bottom, three[2] + bottom], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], is_solid, is_drawn)
		var outs: Array[Vector3] = []
		for i in ring.size():
			var along := flat[(i + 1) % ring.size()] - flat[i]
			outs.append(Vector3(along.y, 0.0, -along.x).normalized())
		for i in ring.size():
			var next := (i + 1) % ring.size()
			if seams.any(func(seam: Array) -> bool: return flat[i] in seam and flat[next] in seam) or lines.any(func(x: float) -> bool: return is_equal_approx(flat[i].x, x) and is_equal_approx(flat[next].x, x)):
				continue
			var out := outs[i]
			var out_from := (out + outs[i - 1]).normalized() if out.dot(outs[i - 1]) > ROUND_DOT else out
			var out_to := (out + outs[next]).normalized() if out.dot(outs[next]) > ROUND_DOT else out
			_add_quad(EDGE_MATTER, [ring[i] + top, ring[next] + top, ring[next] + bottom, ring[i] + bottom], out_from, out_to, is_solid, is_drawn)


## The shape has lost the corners that are in line: on a slope they are needed.
func _find_corners(shape: PackedVector2Array, group: Array[Edge], known: PackedVector2Array, fixed: Dictionary) -> Array[Vector3]:
	var flats: Array[Vector2] = []
	for corner in shape:
		for place in known:
			if place.distance_to(corner) < SAME_PLACE_M * 4.0:
				corner = place
				break
		if corner not in flats:
			flats.append(corner)
	for place in known:
		if place in flats:
			continue
		for i in flats.size():
			var next := flats[(i + 1) % flats.size()]
			if Geometry2D.get_closest_point_to_segment(place, flats[i], next).distance_to(place) < SAME_PLACE_M * 2.0 and minf(place.distance_to(flats[i]), place.distance_to(next)) > SAME_PLACE_M * 4.0:
				flats.insert(i + 1, place)
				break
	var ring: Array[Vector3] = []
	for corner in flats:
		ring.append(fixed[corner] if corner in fixed else Vector3(corner.x, _get_height(corner, group), corner.y))
	var i := 0
	while i < ring.size() and ring.size() > 3:
		if flats[i] not in fixed and _is_between(ring[i], ring[i - 1], ring[(i + 1) % ring.size()]):
			ring.remove_at(i)
			flats.remove_at(i)
		else:
			i += 1
	return ring


## Seen along the road: metres out of the edge of the floor, metres up. From the bottom inside, around.
func _get_section(is_wall: bool) -> Array[Vector2]:
	if is_wall:
		return [Vector2(0.0, -THICKNESS_M), Vector2(0.0, WALL_HEIGHT_M), Vector2(WALL_THICKNESS_M, WALL_HEIGHT_M), Vector2(WALL_THICKNESS_M, -THICKNESS_M)]
	return [Vector2(-BORDER_WIDTH_M, -BORDER_DOWN_M), Vector2(-BORDER_WIDTH_M, BORDER_OUT_M), Vector2(BORDER_OUT_M, BORDER_OUT_M), Vector2(BORDER_OUT_M, -BORDER_DOWN_M)]


func _is_on_other_floor(road: LevelRoad, quad: int, side: float, is_wall: bool) -> bool:
	var from := road.slices[quad]
	var to := road.slices[quad + 1]
	var outs: Array[float] = [0.02, -0.02, -BORDER_WIDTH_M]
	if is_wall:
		outs = [0.02, WALL_THICKNESS_M / 2.0, WALL_THICKNESS_M]
	for other in roads:
		if other == road:
			continue
		var next := 0
		while next < other.slices.size() - 1:
			var k := next
			var near := other.slices[k]
			var gap := near.place.distance_to(from.place)
			var around := from.half_m + LevelRoad.STEP_M + WALL_THICKNESS_M
			next += maxi(1, int((gap - other.widest_half_m - around) / other.longest_step_m))  # none of the slices left out can be near enough
			if not near.has_floor or gap > near.half_m + around:
				continue
			var outline := _get_outline(other, k, k)
			for out in outs:
				for slice: LevelRoad.Slice in [from, to]:
					var corner := slice.get_corner(side, out)
					if absf(corner.y - near.place.y) < THICKNESS_M and Geometry2D.is_point_in_polygon(_flatten(corner), outline):
						return true
	return false


# --- Blocks

func _build_blocks(rows: Array) -> void:
	var body := _add_body("Blocs")
	for row: Dictionary in rows:
		var block := BLOCK.duplicate()
		block.merge(row, true)
		var where := "bloc %d" % (body.get_child_count() + 1)
		_check_words(row, BLOCK.keys(), where)
		for key: String in BLOCK:
			if typeof(block[key]) != typeof(BLOCK[key]):
				problems.append("%s : « %s » n'est pas du bon genre" % [where, key])
		if problems:
			return
		if block.chemin and not roads.any(func(one: LevelRoad) -> bool: return one.name == block.chemin):
			problems.append("%s : le chemin « %s » n'existe pas" % [where, block.chemin])
			return
		var road := find_road(block.chemin)
		var i := road.find_point(block.pres_de)
		if i < 0 or not block.pres_de:
			problems.append("%s : « pres_de » doit nommer un point du chemin « %s »" % [where, road.name])
			return
		if block.taille.size() != 3 or not block.taille.all(func(size_m: Variant) -> bool: return size_m is float and size_m > 0.0) or block.matiere not in LevelRoad.MATTERS:
			problems.append("%s : « taille » doit donner [largeur, hauteur, longueur], au-dessus de 0, et « matiere » exister" % where)
			return
		var slice := road.slices[road.find_slice(road.points[i].at_m + block.avance)]
		var sunk := THICKNESS_M - 0.1 if block.monte == 0.0 else 0.0  # no gap under it on a slope
		var size := Vector3(block.taille[0], block.taille[1] + sunk, block.taille[2])
		var shape := CollisionShape3D.new()
		shape.name = "Bloc%d" % (body.get_child_count() + 1)
		shape.shape = BoxShape3D.new()
		shape.shape.size = size
		shape.position = slice.place + slice.right * block.cote + Vector3.UP * (block.monte - sunk + size.y / 2.0)
		shape.rotation.y = slice.get_heading() - deg_to_rad(block.tourne)
		var picture := MeshInstance3D.new()
		picture.name = "Dessin"
		picture.mesh = BoxMesh.new()
		picture.mesh.size = size
		picture.mesh.material = _get_material(block.matiere)
		shape.add_child(picture)
		body.add_child(shape)
		var drawn := Block.new()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var place := shape.transform * Vector3(corner.x * size.x / 2.0, 0.0, corner.y * size.z / 2.0)
			drawn.flat.append(_flatten(place))
		if Geometry2D.is_polygon_clockwise(drawn.flat):
			drawn.flat.reverse()
		drawn.reach = Geometry2D.offset_polygon(drawn.flat, GAP_M * 2.0, Geometry2D.JOIN_MITER)[0]
		drawn.top_m = shape.position.y + size.y / 2.0
		drawn.matter = block.matiere
		drawn.picture = picture
		_blocks.append(drawn)


# --- Bodies

## Only what the ball touches: art/arrivee.tscn draws it.
func _build_mast() -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = MAST_RADIUS_M
	shape.shape.height = MAST_HEIGHT_M
	shape.position = finish.place + Vector3.UP * (MAST_HEIGHT_M / 2.0 - BALL_RADIUS_M)
	_add_body("Mat").add_child(shape)


func _add_body(body_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = body_name
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 1.0
	add_child(body)
	return body


func _finish_bodies() -> void:
	var body := _add_body("Chemin")
	var shape := CollisionShape3D.new()
	shape.name = "Sol"
	shape.shape = ConcavePolygonShape3D.new()
	shape.shape.set_faces(_solid)
	body.add_child(shape)
	var mesh := ArrayMesh.new()
	for matter: String in _drawn:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _drawn[matter].corners
		arrays[Mesh.ARRAY_NORMAL] = _drawn[matter].normals
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _get_material(matter))
	var picture := MeshInstance3D.new()
	picture.name = "Dessin"
	picture.mesh = mesh
	shape.add_child(picture)
	box = mesh.get_aabb()
	_forget_plan()


## A level can go before it is whole.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_forget_plan()


## The bodies hold all of it now. The edges point at each other: untied, or they would stay in memory for ever.
func _forget_plan() -> void:
	for edge in _edges:
		edge.before = null
		edge.after = null
	for plan: Variant in [_drawn, _edges, _near_edges, _near_floors, _blocks]:
		plan.clear()
	_solid.clear()


func _get_material(matter: String) -> Material:
	return load("res://art/matieres/%s.tres" % matter)
