# One road of a level: turns the points of the file into slices, 0.5 m apart at most. A quad is the piece from one slice to the next.
# How to write the points: docs/developpeur/niveaux.md
class_name LevelRoad
extends RefCounted

const STEP_M := 0.5
const BEND_STEP_M := 0.25  # where the slope changes: on longer flat pieces a fast ball takes off
const TURN_STEP_RAD := 0.05  # under 3 degrees: a wall made of flat pieces turns the ball like a round one
const NEAREST_CUTS_M := 0.03  # thinner quads than this are bad for the physics engine
const SMALLEST_TURN_RAD := 0.0001
const EDGE_TURN_RAD := 0.01
const INNER_EDGE_M := 0.5  # the smallest radius of the inner edge of a turn

const NARROWEST_M := 1.0  # the ball

const EDGES: Array[String] = ["mur", "bordure", "rien"]
const MATTERS: Array[String] = ["herbe", "granit", "quartz", "bois", "plastique"]
const ROLES: Array[String] = ["", "depart", "relais", "arrivee"]
## A point that does not say them takes them from the point before.
const KEPT := {"largeur": 6.0, "matiere": "herbe", "gauche": "bordure", "droite": "bordure", "chute": 3.0}
## These count for one point only.
const OWN := {"nom": "", "role": "", "rayon": 8.0, "arrondi": 4.0, "trou": false, "note": "", "en": []}

class Slice:
	var at_m: float  # from the beginning of the road
	var place: Vector3  # the middle of the floor
	var way: Vector3  # flat, length 1
	var right: Vector3
	var slope: float  # metres up for each metre forward
	var half_m: float
	var point: Dictionary  # its matter and its edges are those of the quad that begins here
	var matter: String
	var has_floor := true  # false over a hole
	var is_welded := false  # the floor of this quad is in the slab of a fork

	func get_corner(side: float, out_m := 0.0, up_m := 0.0) -> Vector3:
		return place + right * side * (half_m + out_m) + Vector3.UP * up_m

	func get_heading() -> float:
		return atan2(-way.x, -way.z)

var name: String
var points: Array[Dictionary] = []  # complete, with at_m, flat (seen from above), turn_rad, half_arc_m and bend_m (length of the vertical curve)
var slices: Array[Slice] = []
var widest_half_m := 0.0
var longest_step_m := NEAREST_CUTS_M  # between two slices that follow each other
var problems := PackedStringArray()


func _init(road_name: String, rows: Array) -> void:
	name = road_name
	_read(rows)
	if problems.is_empty():
		_lay_plan()
	if problems.is_empty():
		_lay_slopes()
		_cut()


func find_point(point_name: String) -> int:
	return points.find_custom(func(point: Dictionary) -> bool: return point.nom == point_name)


## The slice where a point is. Every point has its own.
func find_slice(at_m: float) -> int:
	var best := 0
	for i in slices.size():
		if absf(slices[i].at_m - at_m) < absf(slices[best].at_m - at_m):
			best = i
	return best


func get_place(at_m: float) -> Vector3:
	var flat := _get_flat(at_m)[0] as Vector2
	return Vector3(flat.x, _get_height(at_m), flat.y)


func _complain(point: Dictionary, text: String) -> void:
	problems.append("chemin « %s », point %d %s : %s" % [name, point.number, "« %s »" % point.nom if point.nom else "", text])


func _read(rows: Array) -> void:
	if rows.size() < 2:
		problems.append("chemin « %s » : il faut au moins 2 points" % name)
		return
	var kept := KEPT.duplicate()
	for row: Dictionary in rows:
		var point := OWN.duplicate()
		point.merge(kept, true)
		point.merge(row, true)
		point.number = points.size() + 1
		points.append(point)
		for key: String in row:
			if key not in KEPT and key not in OWN:
				_complain(point, "mot inconnu « %s »" % key)
			elif typeof(row[key]) != typeof(KEPT.get(key, OWN.get(key))):
				_complain(point, "« %s » n'est pas du bon genre" % key)
			elif key == "largeur" and row.largeur < NARROWEST_M:
				_complain(point, "« largeur » : %.0f m au moins, la bille ne passe pas" % NARROWEST_M)
			elif key == "nom" and row.nom and find_point(row.nom) < points.size() - 1:
				_complain(point, "ce nom est déjà pris sur ce chemin")
		if point.en is not Array or point.en.size() != 3:
			_complain(point, "« en » doit donner [x, y, z]")
			return
		point.flat = Vector2(point.en[0], point.en[2])
		for choice: Array in [["gauche", EDGES], ["droite", EDGES], ["matiere", MATTERS], ["role", ROLES]]:
			if point[choice[0]] not in choice[1]:
				_complain(point, "« %s » : choisir parmi %s" % [choice[0], ", ".join(choice[1])])
		for key: String in KEPT:
			kept[key] = point[key]


# --- Seen from above: straight lines, joined by arcs of circle

func _lay_plan() -> void:
	var last := points.size() - 1
	for i in points.size():
		var point := points[i]
		point.turn_rad = 0.0
		point.half_arc_m = 0.0
		point.cut_m = 0.0  # from the corner to where the arc begins
		if i < last:
			if points[i].flat.distance_to(points[i + 1].flat) < STEP_M:
				_complain(point, "le point suivant est à moins de %.1f m, vu de dessus" % STEP_M)
				return
			point.way = point.flat.direction_to(points[i + 1].flat)
		if i == 0 or i == last:
			continue
		var turn: float = points[i - 1].way.angle_to(point.way)
		if absf(turn) < SMALLEST_TURN_RAD:
			continue
		if absf(turn) > EDGE_TURN_RAD:
			if point.trou or points[i - 1].trou:
				_complain(point, "pas de virage au bord d'un trou : aligner ce point avec ses voisins")
			if point.rayon < point.largeur / 2.0 + INNER_EDGE_M:
				_complain(point, "rayon %.1f trop petit pour une largeur de %.1f : %.1f au moins" % [point.rayon, point.largeur, point.largeur / 2.0 + INNER_EDGE_M])
		point.turn_rad = turn
		point.half_arc_m = absf(turn) * point.rayon / 2.0
		point.cut_m = point.rayon * tan(absf(turn) / 2.0)
	var at_m := 0.0
	points[0].at_m = 0.0
	for i in last:
		var length: float = points[i].flat.distance_to(points[i + 1].flat)
		var next := points[i + 1]
		var straight: float = length - points[i].cut_m - next.cut_m
		if straight < -0.001:
			_complain(next, "le virage ne tient pas : %.1f m manquent entre ce point et le précédent (écarter les points ou baisser « rayon »)" % -straight)
			return
		at_m += points[i].half_arc_m + maxf(straight, 0.0) + next.half_arc_m
		next.at_m = at_m


## [place, way] seen from above.
func _get_flat(at_m: float) -> Array:
	var i := _find_before(at_m)
	for near: int in [i, i + 1]:
		var point := points[near]
		var from_middle: float = at_m - point.at_m
		if absf(from_middle) < point.half_arc_m:
			var way_in: Vector2 = points[near - 1].way
			var turned: float = signf(point.turn_rad) * (from_middle + point.half_arc_m) / point.rayon
			var to_centre: Vector2 = way_in.rotated(signf(point.turn_rad) * PI / 2.0) * point.rayon
			var centre: Vector2 = point.flat - way_in * point.cut_m + to_centre
			return [centre - to_centre.rotated(turned), way_in.rotated(turned)]
	var after_arc: float = at_m - points[i].at_m - points[i].half_arc_m
	return [points[i].flat + points[i].way * (points[i].cut_m + after_arc), points[i].way]


## The last point before this distance, never the very last of the road.
func _find_before(at_m: float) -> int:
	var i := points.size() - 2
	while i > 0 and points[i].at_m > at_m:
		i -= 1
	return i


# --- Seen from the side: straight slopes, joined by smooth curves

func _lay_slopes() -> void:
	var last := points.size() - 1
	for i in last:
		points[i].slope = (points[i + 1].en[1] - points[i].en[1]) / (points[i + 1].at_m - points[i].at_m)
	points[last].slope = points[last - 1].slope
	for i in points.size():
		var is_edge: bool = i == 0 or i == last or points[i].trou or points[i - 1].trou
		points[i].bend_m = 0.0 if is_edge else minf(points[i].arrondi, minf(points[i].at_m - points[i - 1].at_m, points[i + 1].at_m - points[i].at_m))


func _get_height(at_m: float) -> float:
	var i := _find_before(at_m)
	for near: int in [i, i + 1]:
		var from_point: float = at_m - points[near].at_m
		var half: float = points[near].bend_m / 2.0
		if absf(from_point) < half:
			var change: float = points[near].slope - points[near - 1].slope
			return points[near].en[1] + points[near - 1].slope * from_point + change * (from_point + half) ** 2 / (4.0 * half)
	return points[i].en[1] + points[i].slope * (at_m - points[i].at_m)


func _get_slope(at_m: float) -> float:
	var i := _find_before(at_m)
	for near: int in [i, i + 1]:
		var from_point: float = at_m - points[near].at_m
		var half: float = points[near].bend_m / 2.0
		if absf(from_point) < half:
			return lerpf(points[near - 1].slope, points[near].slope, (from_point + half) / (2.0 * half))
	return points[i].slope


# --- Slices

func _cut() -> void:
	for i in points.size() - 1:
		var point := points[i]
		var next := points[i + 1]
		var cuts: Array[float] = [point.at_m]
		var bends: Array[float] = [
			point.at_m + point.half_arc_m, next.at_m - next.half_arc_m,
			point.at_m + point.bend_m / 2.0, next.at_m - next.bend_m / 2.0]
		bends.sort()
		for bend in bends:
			if bend - cuts[-1] > NEAREST_CUTS_M and next.at_m - bend > NEAREST_CUTS_M:
				cuts.append(bend)
		cuts.append(next.at_m)
		for k in cuts.size() - 1:
			var middle := (cuts[k] + cuts[k + 1]) / 2.0
			var step := STEP_M
			for turning: Dictionary in [point, next]:
				if absf(middle - turning.at_m) < turning.half_arc_m:
					step = minf(step, turning.rayon * TURN_STEP_RAD)
				if absf(middle - turning.at_m) < turning.bend_m / 2.0:
					step = minf(step, BEND_STEP_M)
			var count := ceili((cuts[k + 1] - cuts[k]) / step - 0.001)
			for part in count:
				_add_slice(lerpf(cuts[k], cuts[k + 1], float(part) / count), point, next)
	_add_slice(points[-1].at_m, points[-2], points[-1])
	slices[-1].point = points[-1]
	slices[-1].matter = points[-1].matiere
	slices[-1].has_floor = false
	for i in slices.size():
		widest_half_m = maxf(widest_half_m, slices[i].half_m)
		longest_step_m = maxf(longest_step_m, slices[i].place.distance_to(slices[maxi(i - 1, 0)].place))


func _add_slice(at_m: float, point: Dictionary, next: Dictionary) -> void:
	var slice := Slice.new()
	var flat := _get_flat(at_m)
	slice.at_m = at_m
	slice.place = Vector3(flat[0].x, _get_height(at_m), flat[0].y)
	slice.way = Vector3(flat[1].x, 0.0, flat[1].y)
	slice.right = slice.way.cross(Vector3.UP)
	slice.slope = _get_slope(at_m)
	slice.half_m = lerpf(point.largeur, next.largeur, smoothstep(point.at_m, next.at_m, at_m)) / 2.0
	slice.point = point
	slice.matter = point.matiere
	slice.has_floor = not point.trou
	slices.append(slice)
