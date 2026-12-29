# Puts the things on the island: clusters along the paths, the signs of the turns and of the choice, a broken fence behind each side of every hole.
# Everything is told from the path (name of a point, metres along it, metres out), so it follows the level. Run ile_terrain.gd before.
# A thing that would hide the ball or the way, touch the path, or stand on nothing is moved outwards, then left out: the list at the end says so.
# Writes res://art/ile/decor.json, read by ile.gd. python espace/artiste/ile.py refaire does both scripts, then measures.
extends SceneTree

const LEVEL := "res://niveaux/tutoriel.json"
const TARGET := "res://art/ile/decor.json"
const SEED := 11
const SUNK_M := 0.1
const NEAR_M := 0.4  # from the outside of a path
const STEEPEST_M := 0.55  # between the lowest and the highest ground under a foot
const PUSH_M: Array[float] = [0.0, 1.5, 3.0, 4.5, 6.0]

## A cluster: [file, metres along the path, metres out, size]. One big thing, two or three middle ones, low plants at its foot.
const KINDS := {
	"chene": [["ile/chene_large", 0.0, 5.0, 0.95], ["objets/buisson", -4.2, 2.6, 1.0], ["ile/souche_creuse", 3.8, 1.6, 0.9], ["ile/fougere", 2.0, 0.8, 1.3], ["ile/herbes_hautes", -2.0, 1.0, 1.0]],
	"petit_chene": [["objets/chene", 0.0, 3.6, 1.1], ["objets/sapin", 4.4, 5.6, 1.1], ["objets/rocher", -3.0, 1.6, 0.8], ["ile/fougere", 1.6, 1.0, 1.3]],
	"sapins": [["ile/sapin_touffu", 0.0, 4.4, 0.95], ["objets/sapin", -4.2, 3.4, 1.05], ["objets/sapin", 3.8, 6.4, 1.3], ["ile/herbes_hautes", 2.4, 1.0, 1.0], ["ile/fougere", -1.2, 1.2, 1.3]],
	"sapinière": [["objets/sapin", 0.0, 3.4, 1.25], ["objets/sapin", -3.6, 5.4, 1.45], ["objets/sapin", 3.4, 5.0, 1.0], ["objets/buisson", 2.2, 1.6, 0.9]],
	"rochers": [["ile/rocher_mousse", 0.0, 2.4, 1.1], ["objets/rocher", 3.4, 3.2, 0.8], ["ile/herbes_hautes", -2.6, 1.4, 1.0], ["ile/fougere", 2.0, 1.0, 1.2]],
	"bois_mort": [["ile/tronc_couche", 0.0, 1.8, 0.9], ["ile/souche_creuse", 3.8, 2.8, 0.95], ["objets/buisson", -4.0, 3.2, 1.0], ["ile/fougere", 1.4, 0.7, 1.2]],
	"rive": [["ile/rocher_mousse", 0.0, 0.4, 0.8], ["ile/herbes_hautes", 2.0, 0.0, 1.1], ["ile/herbes_hautes", -2.2, 0.2, 0.9]],
	"ruine": [["ile/ruine_mur", 0.0, 4.4, 1.0], ["ile/ruine_colonne", 5.4, 3.0, 0.9], ["objets/buisson", -2.6, 2.4, 0.9], ["ile/fougere", 1.4, 1.2, 1.3]],
}
## [road, point, metres after it along the path, side (-1 left), metres out from the edge, kind]
const CLUSTERS: Array[Array] = [
	[0, "depart", 3.0, -1.0, 2.0, "chene"], [0, "depart", 16.0, -1.0, 3.0, "ruine"], [0, "depart", 6.0, 1.0, 2.0, "rochers"],
	[0, "relais elan", 2.0, 1.0, 5.0, "petit_chene"], [0, "montee", 4.0, 1.0, 6.5, "bois_mort"], [0, "descente", 2.0, 1.0, 6.5, "sapins"],
	[0, "poche", 3.0, 1.0, 3.0, "rochers"],
	[0, "planche fin", 3.0, -1.0, 9.0, "sapinière"], [0, "petit tremplin", -2.0, -1.0, 10.0, "rochers"],
	[0, "choix", 14.0, -1.0, 6.5, "chene"], [0, "detour 1", 14.0, -1.0, 1.5, "bois_mort"],
	[0, "detour 2", 13.0, -1.0, 5.0, "sapins"],
	[0, "grande montee", 2.0, 1.0, 7.0, "sapinière"], [0, "grande montee", 12.0, -1.0, 7.0, "chene"], [0, "sommet", -4.0, 1.0, 7.0, "rochers"],
	[0, "plongeon", 0.0, -1.0, 7.0, "sapinière"], [0, "elan final", -4.0, 1.0, 9.0, "sapins"], [0, "elan final", 2.0, -1.0, 9.0, "bois_mort"],
	[0, "ile", 6.0, 1.0, 7.0, "petit_chene"], [0, "ile", 11.0, -1.0, 7.0, "rochers"], [0, "arrivee", 8.0, -1.0, 7.0, "sapinière"],
	[0, "choix", 6.0, 1.0, 12.0, "sapins"], [0, "depart", 20.0, 1.0, 7.0, "bois_mort"], [1, "bas jaune", 3.0, 1.0, 9.0, "rochers"],
]
## Seen by a ball that arrives: [road, point, metres ahead of the corner, metres to the right, file, degrees, size]. 0 degrees: across the way.
const SIGNS: Array[Array] = [
	# First turn, and across the edge of the void.
	[0, "bord du vide", 18.8, -2.0, "objets/cloture", 0.0, 1.1], [0, "bord du vide", 18.8, -5.5, "objets/cloture", 0.0, 1.1], [0, "bord du vide", 19.2, 1.2, "objets/fleurs", 0.0, 1.2],
	[0, "virage gauche", 7.4, 1.9, "objets/cloture", 0.0, 1.15], [0, "virage gauche", 7.4, -1.8, "objets/cloture", 0.0, 1.15], [0, "virage gauche", 7.6, -5.0, "objets/fleurs", 0.0, 1.2],
	[0, "virage gauche", 12.0, 3.0, "objets/chene", 40.0, 1.2], [0, "virage gauche", 13.0, -3.4, "objets/sapin", 0.0, 1.3], [0, "virage gauche", 10.4, 0.0, "objets/buisson", 0.0, 1.0],
	# The choice: flowers towards the safe way, a fence between the two.
	[0, "detour 1", -3.9, -7.2, "objets/fleurs", 80.0, 1.4], [0, "detour 1", -7.1, -7.3, "objets/fleurs", 100.0, 1.4], [0, "detour 1", -10.3, -7.2, "objets/fleurs", 80.0, 1.4],
	[0, "detour 1", 11.3, 0.6, "objets/cloture", -48.0, 1.2], [0, "detour 1", 13.9, -2.2, "objets/cloture", -48.0, 1.2],
	# The pocket: the way comes back.
	[0, "rebond", 9.6, 1.8, "objets/cloture", 0.0, 1.15], [0, "rebond", 9.6, -1.8, "objets/cloture", 0.0, 1.15], [0, "rebond", 9.6, -5.4, "objets/cloture", 0.0, 1.15],
	[0, "rebond", 9.6, -9.0, "objets/fleurs", 0.0, 1.3],
	[0, "rebond", 14.6, 5.0, "ile/sapin_touffu", 0.0, 0.95], [0, "rebond", 15.6, 0.6, "objets/chene", 60.0, 1.2], [0, "rebond", 13.6, -3.6, "objets/buisson", 0.0, 1.1], [0, "rebond", 16.0, -7.0, "objets/sapin", 0.0, 1.2],
	# The lake, then the far bank of the last ravine.
	[0, "detour 2", 5.6, 1.8, "objets/cloture", 0.0, 1.15], [0, "detour 2", 5.6, -1.8, "objets/cloture", 0.0, 1.15], [0, "detour 2", 4.6, 5.6, "objets/fleurs", -20.0, 1.3],
	[0, "detour 2", 25.5, 1.0, "objets/sapin", 0.0, 1.4], [0, "detour 2", 25.0, -5.0, "ile/sapin_touffu", 0.0, 1.0], [0, "detour 2", 16.0, 6.4, "ile/rocher_mousse", 30.0, 1.0], [0, "detour 2", 13.6, 6.0, "ile/herbes_hautes", 0.0, 1.1],
	[0, "detour 2", 17.0, -14.6, "ile/herbes_hautes", 0.0, 1.1], [0, "detour 2", 18.6, -13.0, "objets/rocher", 0.0, 0.9],
	[0, "detour 3", 12.4, 1.8, "objets/cloture", 0.0, 1.2], [0, "detour 3", 12.4, -1.9, "objets/cloture", 0.0, 1.2], [0, "detour 3", 12.6, -5.2, "objets/fleurs", 0.0, 1.3],
	[0, "detour 3", 17.0, 2.0, "objets/sapin", 0.0, 1.4], [0, "detour 3", 18.0, -3.6, "objets/chene", 100.0, 1.2],
	# Behind the mast's place, on both sides: nothing behind the mast itself.
	[0, "arrivee", 25.0, 10.5, "ile/sapin_touffu", 0.0, 1.0], [0, "arrivee", 28.0, 14.5, "objets/sapin", 0.0, 1.3], [0, "arrivee", 19.0, 11.5, "ile/rocher_mousse", 60.0, 0.9],
	[0, "arrivee", 27.0, -11.5, "objets/chene", 20.0, 1.3], [0, "arrivee", 24.0, -14.5, "objets/buisson", 0.0, 1.1], [0, "arrivee", 30.0, -7.5, "objets/sapin", 0.0, 1.1],
]
## The two sides of each hole, on the far bank of its gash, so that the gash stays open before the eye:
## [road, the lip, metres from the middle of the path on the left, on the right, size]
const HOLES: Array[Array] = [
	[0, "planche ouverte", 5.2, 5.2, 1.1],
	[0, "petit trou", 8.0, 8.0, 1.1],
	[1, "trou jaune", 8.4, 8.4, 1.1],
	[0, "grand trou", 11.5, 11.5, 1.2],
]
const BANK_M := 0.9  # from the edge of the gash to the fence

var _level: Level
var _looks: RefCounted
var _ground: Array[TriangleMesh] = []
var _water: Array[TriangleMesh] = []  # the lake and the sea
var _models := {}  # file -> {mesh, some of its points, reach, solid, foot}
var _dice := RandomNumberGenerator.new()
var _things: Array = []
var _left_out := PackedStringArray()
var _moved := 0


func _init() -> void:
	_dice.seed = SEED
	_level = Level.open(LEVEL)
	_looks = preload("ile_regards.gd").new(_level)
	var land: Node3D = load("res://art/ile/terrain.scn").instantiate()
	for piece: MeshInstance3D in land.get_children():
		if piece.name in ["Lac", "Mer"]:
			_water.append(piece.mesh.generate_triangle_mesh())
		else:
			_ground.append(piece.mesh.generate_triangle_mesh())
	land.free()
	_fill()
	FileAccess.open(_get_target(), FileAccess.WRITE).store_string(JSON.stringify({"objets": _things}, "", false).replace("],[\"", "],\n[\"") + "\n")
	print("DECOR %d objets posés, dont %d poussés vers le dehors ; %d laissés de côté" % [_things.size(), _moved, _left_out.size()])
	for text in _left_out:
		print("DECOR laissé : " + text)
	_level.free()
	quit(0)


## These two are changed by espace/artiste/cuisson/fournir.gd, the trial of a fuller place.
func _get_target() -> String:
	return TARGET


func _fill() -> void:
	for row in HOLES:
		_put_fences(row)
	for row in SIGNS:
		var frame := _get_arrival(row[0], row[1])
		_put(row[4], frame * Vector3(row[3], 0.0, -row[2]), -frame.basis.z, _get_degrees(frame) + row[5], row[6], "%s : signe" % row[1])
	for row in CLUSTERS:
		_put_cluster(row)


## Where a ball arrives at a corner: origin on the corner, -z ahead, x to the right.
func _get_arrival(r: int, point_name: String) -> Transform3D:
	var road := _level.roads[r]
	var point := road.points[road.find_point(point_name)]
	var before := road.slices[road.find_slice(point.at_m - absf(point.turn_rad) * point.rayon / 2.0 - 1.0)]
	return Transform3D(Basis(before.right, Vector3.UP, -before.way), Vector3(point.en[0], point.en[1], point.en[2]))


func _get_degrees(frame: Transform3D) -> float:
	return rad_to_deg(atan2(frame.basis.z.x, frame.basis.z.z))


func _put_cluster(row: Array) -> void:
	var road := _level.roads[row[0]]
	var slice := road.slices[road.find_slice(road.points[road.find_point(row[1])].at_m + row[2])]
	var out: Vector3 = slice.right * row[3]
	var turn := _dice.randf_range(-20.0, 20.0)
	var mirror := -1.0 if _dice.randf() < 0.5 else 1.0
	for part: Array in KINDS[row[5]]:
		var at: Vector3 = slice.get_corner(row[3], row[4] + part[2] + _dice.randf_range(-0.4, 0.4)) + slice.way * (part[1] * mirror + _dice.randf_range(-0.5, 0.5))
		var degrees := _dice.randf_range(0.0, 360.0)
		if part[0] in ["ile/tronc_couche", "ile/ruine_mur"]:  # long things lie along the path
			degrees = rad_to_deg(slice.get_heading()) + 90.0 * signf(row[3]) + 90.0 + turn
		_put(part[0], at, out, degrees, part[3] * _dice.randf_range(0.9, 1.12), "%s +%d : %s" % [row[1], row[2], row[5]])


func _put(file: String, at: Vector3, out: Vector3, degrees: float, size: float, where: String) -> void:
	var why := ""
	for push in PUSH_M:
		var thing := [file, [snappedf(at.x + out.x * push, 0.1), 0.0, snappedf(at.z + out.z * push, 0.1)], snappedf(fposmod(degrees, 360.0), 1.0), snappedf(size, 0.01)]
		var problem := _settle(thing)
		if not problem:
			_things.append(thing)
			_moved += 1 if push > 0.0 else 0
			return
		if not why:
			why = problem
	_left_out.append("%s, %s (%s)" % [where, file.get_file(), why])


## Puts the foot on the ground. Returns what is wrong there.
func _settle(thing: Array) -> String:
	var model := _get_model(thing[0])
	var place: Transform3D = load("res://art/ile.gd").get_place(thing)
	var low := INF
	var high := -INF
	for corner: Vector3 in model.foot:
		var y := _find_ground(place * corner)
		low = minf(low, y)
		high = maxf(high, y)
	if low == -INF:
		return "pas de sol"
	if high - low > STEEPEST_M:
		return "trop en pente"
	thing[1][1] = snappedf(low - SUNK_M, 0.01)
	place = load("res://art/ile.gd").get_place(thing)
	if _looks.find_gap(place * (model.some as PackedVector3Array), place.origin, model.reach * thing[3]) < NEAR_M:
		return "trop près du chemin"
	if "cassee" not in thing[0] and _looks.is_in_flight(model.mesh, place):  # the signs of the yellow hole stay
		return "dans le couloir du grand vol"
	for other: Array in _things:
		if _is_big(thing[0]) and _is_big(other[0]) and Vector2(other[1][0] - thing[1][0], other[1][2] - thing[1][2]).length() < 2.4:
			return "dans un autre objet"
	var hidden: PackedStringArray = _looks.find_hidden(model.mesh, model.solid, place, 1)
	return hidden[0] if hidden else ""


func _is_big(file: String) -> bool:
	return not ("fougere" in file or "herbes" in file or "fleurs" in file)


func _get_model(file: String) -> Dictionary:
	if file not in _models:
		var scene: Node3D = load("res://art/%s.glb" % file).instantiate()
		var mesh: Mesh = scene.find_children("*", "MeshInstance3D", true, false)[0].mesh
		scene.free()
		var faces := mesh.get_faces()
		var foot: Array[Vector3] = []
		for i in range(0, faces.size(), 5):
			if faces[i].y < 0.1:
				foot.append(faces[i])
		var some := PackedVector3Array()
		var reach := 0.0
		for i in range(0, faces.size(), 7):
			some.append(faces[i])
			reach = maxf(reach, Vector2(faces[i].x, faces[i].z).length())
		_models[file] = {"mesh": mesh, "some": some, "reach": reach, "solid": mesh.generate_triangle_mesh(), "foot": foot}
	return _models[file]


func _find_ground(at: Vector3) -> float:
	var from := Vector3(at.x, 30.0, at.z)
	var to := Vector3(at.x, -30.0, at.z)
	var highest := -INF
	for piece in _ground:
		var hit := piece.intersect_segment(from, to)
		if hit and hit.normal.y > 0.5:
			highest = maxf(highest, hit.position.y)
	for piece in _water:  # the sea goes on under the whole island
		var hit := piece.intersect_segment(from, to)
		if hit and hit.position.y > highest:
			return -INF
	return highest


# --- Holes

func _put_fences(row: Array) -> void:
	var road := _level.roads[row[0]]
	var lip := road.points[road.find_point(row[1])]
	var slice := road.slices[road.find_slice(lip.at_m - 0.6)]
	var degrees := rad_to_deg(slice.get_heading())
	for side: float in [-1.0, 1.0]:
		var problem := ""
		for step in 60:  # the nearest place that suits: farther behind the gash, then farther from the path
			var at := _find_far_bank(Vector3(lip.en[0], 0.0, lip.en[2]), slice, side * (row[2 if side < 0.0 else 3] + 0.5 * (step / 6)))
			at += slice.way * (BANK_M + 0.5 * (step % 6))
			var thing := ["objets/cloture_cassee", [snappedf(at.x, 0.1), 0.0, snappedf(at.z, 0.1)], snappedf(fposmod(degrees + (0.0 if side < 0.0 else 180.0), 360.0), 1.0), row[4]]
			problem = _settle(thing)
			if not problem:
				_things.append(thing)
				break
		if problem:
			_left_out.append("%s : trou, cloture_cassee (%s)" % [row[1], problem])


## Straight ahead from beside the lip: over the gash, to the lawn behind it.
func _find_far_bank(lip: Vector3, slice: LevelRoad.Slice, aside: float) -> Vector3:
	var at := lip + slice.right * aside
	var was_in := false
	for i in 240:
		var is_in := _find_ground(at + slice.way * 0.1 * i) < -3.0
		if was_in and not is_in:
			return at + slice.way * 0.1 * i
		was_in = is_in
	return at
