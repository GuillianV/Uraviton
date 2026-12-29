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

var level_name := ""
var number := 0
var roads: Array[LevelRoad] = []  # the first one is the main road
var forks: Array[Dictionary] = []  # for each other road: {from_m, to_m} on the main road
## {name, place, heading, half_m, way, at_m}. place: where to put the ball.
var start := {}
var finish := {}  # the foot of the mast
var relays: Array[Dictionary] = []
var problems := PackedStringArray()

var _drawn := {}  # matter -> Surface
var _solid := PackedVector3Array()
var _cells := {}  # square of the ground -> slices of the roads near it
var _box: AABB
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
	level_name = data.get("nom", "")
	number = int(data.get("numero", 0))
	for row: Dictionary in data.get("chemins", []):
		_check_words(row, ROAD_KEYS, "chemin « %s »" % row.get("nom", ""))
		_steps.append(_add_road.bind(row))
	if _steps.is_empty():
		problems.append("il faut au moins un chemin")
	_steps.append(_join_roads)
	for i in data.get("chemins", []).size():
		_steps.append(_build_road.bind(i))
		for side: float in [-1.0, 1.0]:
			for part in EDGE_PARTS:
				_steps.append(_add_edges.bind(i, side, part))
	_steps.append(_build_blocks.bind(data.get("blocs", [])))
	_steps.append(_build_mast)
	_steps.append(_finish_bodies)
	_steps.append(_sort_in_cells)
	_steps.append(_add_decor.bind(data.get("decor", "")))


func _join_roads() -> void:
	for i in range(1, roads.size()):
		for end: float in [0.0, 1.0]:
			_weld(roads[i], end == 0.0, forks[i - 1].from_m if end == 0.0 else forks[i - 1].to_m)
	_find_roles()


func _add_decor(decor: String) -> void:
	if decor and ResourceLoader.exists(decor):
		add_child(load(decor).instantiate())


func _check_words(row: Dictionary, words: Array, where: String) -> void:
	for key: String in row:
		if key not in words:
			problems.append("%s : mot inconnu « %s »" % [where, key])


## Another road begins and ends on the middle of the main one: two points are added for that.
func _add_road(row: Dictionary) -> void:
	var road_name: String = row.get("nom", "principal" if roads.is_empty() else "")
	var rows: Array = row.get("points", []).duplicate()
	if roads:
		var ends: Array[float] = []
		for key: String in ["de", "vers"]:
			var i := roads[0].find_point(row.get(key, ""))
			if not row.get(key, "") or i < 0:
				problems.append("chemin « %s » : « %s » doit nommer un point du chemin principal" % [road_name, key])
				return
			ends.append(roads[0].points[i].at_m)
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
			var spot := {"name": point.nom, "place": slice.place + Vector3.UP * BALL_RADIUS_M, "heading": slice.get_heading(), "half_m": slice.half_m, "way": slice.way, "at_m": point.at_m}
			if point.role == "relais":
				relays.append(spot)
			elif road != roads[0]:
				problems.append("« %s » doit être sur le chemin principal" % point.role)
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


func get_box() -> AABB:
	return _box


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
	var branch := _get_outline(road, mini(end, last), maxi(end, last))
	var touched: Array[int] = []
	for i in range(low, high + 1):
		if _overlap(_get_outline(main, i, i), branch):
			touched.append(i)
	var first_quad: int = touched[0]
	var last_quad: int = touched[-1]
	var height := main.get_place(main_m).y
	for piece: Array in [[main, first_quad, last_quad], [road, mini(end, last), maxi(end, last)]]:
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
	for piece: Array in [[main, first_quad, last_quad], [road, mini(end, last), maxi(end, last)]]:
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
		var corner := road.slices[i].get_corner(-1.0)
		outline.append(Vector2(corner.x, corner.z))
	for i in range(last + 1, first - 1, -1):
		var corner := road.slices[i].get_corner(1.0)
		outline.append(Vector2(corner.x, corner.z))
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
	outline = PackedVector2Array(corners.map(func(corner: Vector3) -> Vector2: return Vector2(corner.x, corner.z)))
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
func _add_triangle(matter: String, corners: Array[Vector3], normals: Array[Vector3], is_solid := true) -> void:
	var order: Array[int] = [0, 1, 2]
	if (corners[2] - corners[0]).cross(corners[1] - corners[0]).dot(normals[0] + normals[1] + normals[2]) < 0.0:
		order = [0, 2, 1]
	var skin: Surface = _drawn.get_or_add(matter, Surface.new())
	for i in order:
		skin.corners.append(corners[i])
		skin.normals.append(normals[i])
		if is_solid:
			_solid.append(corners[i])


## corners: around the quad. The first and the last one face normal_from, the two others normal_to.
func _add_quad(matter: String, corners: Array[Vector3], normal_from: Vector3, normal_to: Vector3, is_solid := true) -> void:
	_add_triangle(matter, [corners[0], corners[1], corners[2]], [normal_from, normal_to, normal_to], is_solid)
	_add_triangle(matter, [corners[0], corners[2], corners[3]], [normal_from, normal_to, normal_from], is_solid)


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


## Walls and drawn borders of one side. They leave the way free where another road begins.
func _add_edges(i_road: int, side: float, part: int) -> void:
	var road := roads[i_road]
	var count := road.slices.size() - 1
	var first := count * part / EDGE_PARTS
	var last := count * (part + 1) / EDGE_PARTS - 1
	var kinds := {-1: "rien", count: "rien"}
	for i in range(maxi(first - 1, 0), mini(last + 1, count - 1) + 1):
		var from := road.slices[i]
		var kind: String = from.point["gauche" if side < 0.0 else "droite"] if from.has_floor else "rien"
		if kind != "rien" and _is_on_other_floor(road, i, side, kind == "mur"):
			kind = "rien"
		kinds[i] = kind
	for i in range(first, last + 1):
		if kinds[i] == "rien":
			continue
		var is_wall: bool = kinds[i] == "mur"
		var section := _get_section(is_wall)
		var from := road.slices[i]
		var to := road.slices[i + 1]
		var here := section.map(func(corner: Vector2) -> Vector3: return from.get_corner(side, corner.x, corner.y))
		var there := section.map(func(corner: Vector2) -> Vector3: return to.get_corner(side, corner.x, corner.y))
		var facing: Array[Vector2] = [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP]  # Vector2.DOWN is y + 1: up here
		for k in 4:
			var next := (k + 1) % 4
			var out_from := from.right * side * facing[k].x + Vector3.UP * facing[k].y
			var out_to := to.right * side * facing[k].x + Vector3.UP * facing[k].y
			_add_quad(EDGE_MATTER, [here[k], there[k], there[next], here[next]], out_from, out_to, is_wall)
		if kinds[i - 1] != kinds[i]:
			_add_quad(EDGE_MATTER, [here[0], here[1], here[2], here[3]], -from.way, -from.way, is_wall)
		if kinds[i + 1] != kinds[i]:
			_add_quad(EDGE_MATTER, [there[0], there[1], there[2], there[3]], to.way, to.way, is_wall)


## Seen along the road: metres out of the edge of the floor, metres up. From the bottom inside, around.
func _get_section(is_wall: bool) -> Array[Vector2]:
	if is_wall:
		return [Vector2(0.0, -THICKNESS_M), Vector2(0.0, WALL_HEIGHT_M), Vector2(WALL_THICKNESS_M, WALL_HEIGHT_M), Vector2(WALL_THICKNESS_M, -THICKNESS_M)]
	return [Vector2(-BORDER_WIDTH_M, -BORDER_DOWN_M), Vector2(-BORDER_WIDTH_M, BORDER_OUT_M), Vector2(BORDER_OUT_M, BORDER_OUT_M), Vector2(BORDER_OUT_M, -BORDER_DOWN_M)]


func _is_on_other_floor(road: LevelRoad, quad: int, side: float, is_wall: bool) -> bool:
	var from := road.slices[quad]
	var to := road.slices[quad + 1]
	var outs: Array[float] = [-0.02]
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
					if absf(corner.y - near.place.y) < THICKNESS_M and Geometry2D.is_point_in_polygon(Vector2(corner.x, corner.z), outline):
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
		var road := roads[0]
		for one in roads:
			if one.name == block.chemin:
				road = one
		var i := road.find_point(block.pres_de)
		if i < 0 or not block.pres_de:
			problems.append("%s : « pres_de » doit nommer un point du chemin « %s »" % [where, road.name])
			return
		if block.taille.size() != 3 or block.matiere not in LevelRoad.MATTERS:
			problems.append("%s : « taille » doit donner [largeur, hauteur, longueur], et « matiere » exister" % where)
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
	_box = mesh.get_aabb()


func _get_material(matter: String) -> Material:
	return load("res://art/matieres/%s.tres" % matter)
