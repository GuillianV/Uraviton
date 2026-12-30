# M067: the things of the whole island. The first turn as in the trial that was liked (cuisson/fournir.gd), then each place with its own plants,
# then the far hills. Same rules as ile_decor.gd, and one more: nothing between the eye and a hole that comes.
# The grass is not here: it is sown by vivant.py. Argument after "--": where to write the places.
extends "../cuisson/fournir.gd"

const SOWN := ["ile/herbes_hautes", "objets/touffe"]  # taken by the grass that is sown, for far fewer triangles
const TREE_TO_GASH_M := 5.0
const LOW_TO_GASH_M := 1.5
const MOST_SUNK_M := 0.25  # more: the ground is too steep there
## [least and most metres out, metres between two things, how much of the ground is covered (0 to 1)]: trees, middle things, bushes, small things
const LAYERS: Array[Array] = [[9.0, 27.0, 4.2, 0.80], [4.5, 11.0, 3.6, 0.62], [1.8, 15.0, 2.0, 0.72], [0.7, 9.0, 2.1, 0.6]]
## The plants of each place, one mix [file, share, size] for each layer.
const PLANTS := {
	"sapinière": [[["ile/sapin_touffu", 5, 1.0], ["objets/sapin", 5, 1.4]], [["objets/sapin", 5, 1.0], ["ile/rocher_mousse", 2, 1.0], ["ile/tronc_couche", 2, 0.9]],
		[["ile/fougere", 7, 1.5], ["ile/souche_creuse", 2, 0.9], ["objets/rocher", 2, 0.8], ["objets/buisson", 3, 0.9]], [["ile/fougere", 4, 1.2], ["objets/pierres", 1, 0.9]]],
	"clairière": [[["ile/chene_large", 3, 0.95], ["objets/chene", 5, 1.3]], [["objets/chene", 4, 0.9], ["objets/buisson", 3, 1.2]],
		[["objets/buisson", 9, 1.05], ["ile/fougere", 3, 1.3]], [["objets/fleurs", 5, 0.95], ["ile/fougere", 1, 1.1]]],
	"jardin de pierre": [[["ile/chene_large", 2, 1.0], ["objets/chene", 4, 1.3], ["objets/sapin", 2, 1.4]], [["objets/rocher", 3, 1.0], ["ile/rocher_mousse", 3, 1.0], ["objets/buisson", 3, 1.0]],
		[["objets/buisson", 5, 1.0], ["ile/fougere", 5, 1.4], ["objets/rocher", 2, 0.8]], [["objets/pierres", 3, 1.0], ["objets/fleurs", 2, 0.9]]],
	"éboulis": [[["objets/sapin", 5, 1.3], ["ile/sapin_touffu", 2, 0.9]], [["ile/rocher_mousse", 5, 1.1], ["objets/rocher", 3, 1.1], ["objets/sapin", 1, 0.9]],
		[["objets/rocher", 5, 0.75], ["ile/fougere", 4, 1.3], ["objets/buisson", 3, 0.85]], [["objets/pierres", 5, 1.0], ["ile/fougere", 1, 1.0]]],
	"bois mort": [[["objets/chene", 3, 1.2], ["ile/sapin_touffu", 4, 1.0], ["objets/sapin", 3, 1.4]], [["ile/tronc_couche", 4, 0.95], ["ile/souche_creuse", 3, 1.0], ["objets/sapin", 2, 1.0]],
		[["ile/souche_creuse", 3, 0.85], ["ile/fougere", 7, 1.4], ["objets/buisson", 4, 1.0]], [["ile/fougere", 3, 1.1], ["objets/pierres", 1, 0.9]]],
	"pré fleuri": [[["objets/chene", 4, 1.25], ["ile/chene_large", 1, 0.95]], [["objets/buisson", 4, 1.2], ["objets/chene", 1, 0.9]],
		[["objets/buisson", 6, 0.95], ["objets/fleurs", 2, 1.0], ["ile/fougere", 2, 1.2]], [["objets/fleurs", 5, 1.0], ["objets/pierres", 1, 0.8]]],
	"lac": [[["objets/chene", 4, 1.3], ["objets/sapin", 3, 1.4]], [["ile/rocher_mousse", 5, 0.95], ["objets/chene", 2, 1.0], ["ile/tronc_couche", 2, 0.9]],
		[["ile/fougere", 8, 1.5], ["objets/rocher", 3, 0.8], ["objets/buisson", 3, 1.0]], [["ile/fougere", 3, 1.2], ["objets/pierres", 2, 1.0], ["objets/fleurs", 1, 0.9]]],
	"montagne": [[["objets/sapin", 7, 1.45], ["ile/sapin_touffu", 4, 1.0]], [["ile/rocher_mousse", 4, 1.1], ["objets/sapin", 3, 0.95], ["objets/rocher", 3, 1.1]],
		[["objets/rocher", 4, 0.8], ["ile/fougere", 3, 1.3], ["objets/buisson", 4, 0.85]], [["objets/pierres", 3, 1.0], ["objets/fleurs", 1, 0.85]]],
	"verger": [[["objets/chene", 6, 1.3], ["ile/chene_large", 2, 1.0], ["objets/sapin", 1, 1.4]], [["objets/chene", 3, 0.95], ["objets/buisson", 4, 1.2], ["ile/rocher_mousse", 1, 0.9]],
		[["objets/buisson", 7, 1.0], ["objets/fleurs", 2, 1.0], ["ile/fougere", 3, 1.3]], [["objets/fleurs", 4, 0.95], ["ile/fougere", 1, 1.1]]],
}
## [road, first and last metre along it, plants]
const PARTS: Array[Array] = [
	[0, 84.0, 114.0, "sapinière"], [0, 114.0, 146.0, "clairière"], [0, 146.0, 186.0, "jardin de pierre"], [0, 186.0, 211.0, "éboulis"], [0, 211.0, 247.0, "bois mort"],
	[0, 247.0, 262.0, "clairière"], [0, 262.0, 300.0, "pré fleuri"], [0, 300.0, 353.0, "lac"], [0, 353.0, 412.0, "montagne"], [0, 412.0, 451.0, "verger"], [1, 0.0, 57.0, "éboulis"],
]
## [point, metres after it, side, metres out, file, degrees from the path, size]
const MORE_RUINS: Array[Array] = [
	["apres", 3.0, -1.0, 6.0, "ile/ruine_mur", 90.0, 1.0], ["apres", 7.0, -1.0, 5.0, "ile/ruine_colonne", 0.0, 1.0], ["vers soi", 1.0, 1.0, 5.0, "ile/ruine_colonne", 0.0, 1.0],
	["detour 2", 14.0, -1.0, 6.0, "ile/ruine_mur", 90.0, 1.0], ["detour 2", 20.0, -1.0, 5.0, "ile/ruine_colonne", 0.0, 1.0], ["sommet", 1.0, 1.0, 7.0, "ile/ruine_colonne", 30.0, 1.0],
	["ile", 7.0, 1.0, 8.0, "ile/ruine_mur", 90.0, 1.0], ["ile", 3.0, 1.0, 6.0, "ile/ruine_colonne", 0.0, 1.0],
]
## The hills to the sea, and both ends of the island: metres from the path, metres between two, how much is covered, mix. Seen from afar.
const HILLS: Array = [9.0, 78.0, 4.4, 0.72, [["objets/sapin", 6, 1.5], ["ile/sapin_touffu", 2, 1.1], ["objets/chene", 5, 1.4], ["objets/buisson", 2, 1.4]]]
## M084, for a wide screen: the coasts and the banks of the holes that the hills left bare. Then what grows under the trees, up to the sea. As HILLS, with the draws at the end.
const COASTS: Array[Array] = [
	[10.0, 78.0, 4.3, 1.5, [["objets/sapin", 5, 1.45], ["ile/sapin_touffu", 2, 1.05], ["objets/chene", 5, 1.35], ["objets/buisson", 3, 1.4]], 9000],
	[7.0, 78.0, 2.7, 0.75, [["objets/buisson", 6, 1.25], ["ile/fougere", 5, 1.6], ["objets/rocher", 2, 0.9], ["objets/fleurs", 2, 1.0]], 9000],
]
const FLOWER_SEEN_M := 12.0  # a flower looks at the path, this far before it
const EYE_FROM_M := 8.0  # what is before a hole: eyes from here to there before its edge
const EYE_TO_M := 34.0

var _gash := {}  # square of 5 m -> points of the holes
var _hole_looks: Array = []  # [eye, side of a hole]
var _feet := {}  # file -> all the points of its foot
var _spots := PackedVector2Array()  # of the paths, every 2 m


func _fill() -> void:
	_read_gash()
	super()
	var seen := {}  # the things of the v7 were looked at one by one: they stay
	for thing: Array in JSON.parse_string(FileAccess.get_file_as_string("res://art/ile/decor.json")).objets:
		seen[_name(thing)] = true
	_things = _things.filter(func(thing: Array) -> bool: return thing[0] not in SOWN and (_name(thing) in seen or not _spoils_hole(thing)))
	for row in MORE_RUINS:
		var road := _level.roads[0]
		var slice := road.slices[road.find_slice(road.points[road.find_point(row[0])].at_m + row[1])]
		_put(row[4], slice.get_corner(row[2], row[3]), slice.right * row[2], rad_to_deg(slice.get_heading()) + row[5], row[6], "ruine")
	for text in _left_out:
		print("DECOR laissé : " + text)
	var noise := FastNoiseLite.new()
	noise.frequency = 1.0 / PATCH_M
	for layer in LAYERS.size():
		noise.seed = 60 + layer
		for part in PARTS:
			_fill_part(part, LAYERS[layer], PLANTS[part[3]][layer], noise)
	_fill_hills(noise, HILLS, 9000, 71)
	for i in COASTS.size():
		_fill_hills(noise, COASTS[i], COASTS[i][5], 80 + i)
	_face_flowers()
	_left_out.clear()


## Seen edge on, the heads of a flower are a purple line. They look to where the ball comes from, give or take a part of their first angle: no draw is used. The large ones are signs, already turned.
func _face_flowers() -> void:
	var turned := 0
	for i in _things.size():
		var thing: Array = _things[i].duplicate(true)
		if thing[0] != "objets/fleurs" or thing[3] > preload("res://art/ile_vivante.gd").SIGN_SIZE:
			continue
		var at := Vector2(thing[1][0], thing[1][2])
		var best := INF
		var seen_from := Vector2.ZERO
		for road in _level.roads:
			for slice in road.slices:
				var spot := Vector2(slice.place.x, slice.place.z)
				if spot.distance_squared_to(at) < best:
					best = spot.distance_squared_to(at)
					seen_from = spot - Vector2(slice.way.x, slice.way.z) * FLOWER_SEEN_M
		var look := seen_from - at
		thing[2] = float(posmod(roundi(rad_to_deg(atan2(look.x, look.y)) + (thing[2] - 180.0) * 0.2), 360))
		if not _settle(thing) and not _spoils_hole(thing):
			_things[i] = thing
			turned += 1
	print("DECOR fleurs tournées : %d" % turned)


func _name(thing: Array) -> String:
	return "%s %.1f %.1f" % [thing[0], thing[1][0], thing[1][2]]


func _fill_part(part: Array, layer: Array, mix: Array, noise: FastNoiseLite) -> void:
	var road := _level.roads[part[0]]
	var many := _spread(mix)
	for i in int((part[2] - part[1]) * 2.0 * (layer[1] - layer[0]) / (layer[2] * layer[2]) * 5.0):
		var slice := road.slices[road.find_slice(_dice.randf_range(part[1], part[2]))]
		var at := slice.get_corner(-1.0 if _dice.randf() < 0.5 else 1.0, _dice.randf_range(layer[0], layer[1]))
		_try(at, many, layer[2], layer[3], noise)


func _fill_hills(noise: FastNoiseLite, hills: Array, draws: int, noise_seed: int) -> void:
	if not _spots:
		for road in _level.roads:
			for i in range(0, road.slices.size(), 4):
				_spots.append(Vector2(road.slices[i].place.x, road.slices[i].place.z))
	var many := _spread(hills[4])
	var before := _things.size()
	noise.seed = noise_seed
	for i in draws:
		var at := Vector3(_dice.randf_range(-78.0, 70.0), 0.0, _dice.randf_range(-300.0, 46.0))
		var near := INF
		for spot in _spots:
			near = minf(near, spot.distance_squared_to(Vector2(at.x, at.z)))
		if near > hills[0] * hills[0] and near < hills[1] * hills[1]:
			_try(at, many, hills[2], hills[3], noise)
	print("DECOR collines : %d objets" % (_things.size() - before))


func _spread(mix: Array) -> Array:
	var many: Array = []
	for part: Array in mix:
		for i in part[1]:
			many.append(part)
	return many


func _try(at: Vector3, many: Array, gap_m: float, cover: float, noise: FastNoiseLite) -> void:
	var part: Array = many[_dice.randi() % many.size()]
	if noise.get_noise_2d(at.x, at.z) * 0.9 + 0.5 > cover or not _is_free(at, gap_m):
		return
	var thing := [part[0], [snappedf(at.x, 0.1), 0.0, snappedf(at.z, 0.1)], float(_dice.randi() % 360), snappedf(part[2] * _dice.randf_range(0.82, 1.2), 0.01)]
	if not _settle(thing) and thing[1][1] > LOWEST_M and not _spoils_hole(thing):
		_things.append(thing)


## The rule of the island looks at one point of the foot out of five. Here all of them are on the ground, as ile_mesure.gd asks.
func _settle(thing: Array) -> String:
	var problem := super(thing)
	if problem:
		return problem
	var place: Transform3D = load("res://art/ile.gd").get_place(thing)
	if _looks.find_gap(place * (_get_model(thing[0]).mesh as Mesh).get_faces(), place.origin, _get_model(thing[0]).reach * thing[3]) < NEAR_M - 0.05:
		return "trop près du chemin"
	var over := 0.0
	for spot: Vector3 in _get_foot(thing[0]):
		var ground := _find_ground(place * spot)
		if ground == -INF:
			return "un pied dans le vide"
		over = maxf(over, (place * spot).y - ground)
	if over > MOST_SUNK_M:
		return "un pied en l'air"
	thing[1][1] = snappedf(thing[1][1] - over, 0.01)
	return ""


func _get_foot(file: String) -> Array:
	if file not in _feet:
		var spots := {}
		for spot in (_get_model(file).mesh as Mesh).get_faces():
			if spot.y < 0.02:
				spots[spot] = true
		_feet[file] = spots.keys()
	return _feet[file]


# --- The holes that come stay in sight

func _read_gash() -> void:
	var land: Node3D = load("res://art/ile/terrain.scn").instantiate()
	for part: MeshInstance3D in land.get_children():
		if part.name in ["Lac", "Mer"]:
			continue
		var arrays := part.mesh.surface_get_arrays(0)
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			if arrays[Mesh.ARRAY_TEX_UV][i].y > 2.5 and arrays[Mesh.ARRAY_TEX_UV][i].y < 3.5:
				var at: Vector3 = arrays[Mesh.ARRAY_VERTEX][i] + part.position
				var key := Vector2i(floori(at.x / 5.0), floori(at.z / 5.0))
				if key not in _gash:
					_gash[key] = PackedVector2Array()
				_gash[key].append(Vector2(at.x, at.z))
	land.free()
	var settings: DrivingSettings = load("res://bille/conduite.tres")
	for road in _level.roads:
		for i in range(0, road.slices.size(), 3):
			var slice := road.slices[i]
			for side: float in [-1.0, 1.0]:
				for out: float in [0.5, 2.5]:
					var edge := slice.get_corner(side, out) + Vector3.DOWN * 0.3
					if _get_gash_gap(Vector2(edge.x, edge.z)) > 1.0:
						continue
					for back_m in range(EYE_FROM_M, EYE_TO_M, 3.0):
						if slice.at_m < back_m:
							continue
						var from := road.slices[road.find_slice(slice.at_m - back_m)]
						var eye := from.place + Vector3.UP * (Level.BALL_RADIUS_M + settings.camera_height_m) - from.way * settings.camera_distance_m
						if rad_to_deg(from.way.angle_to((edge - from.place) * Vector3(1, 0, 1))) < 20.0:
							_hole_looks.append([eye, edge])
	print("DECOR %d regards vers les trous" % _hole_looks.size())


func _get_gash_gap(at: Vector2) -> float:
	var best := 25.0
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for spot: Vector2 in _gash.get(Vector2i(floori(at.x / 5.0) + dx, floori(at.y / 5.0) + dy), PackedVector2Array()):
				best = minf(best, spot.distance_squared_to(at))
	return sqrt(best)


func _spoils_hole(thing: Array) -> bool:
	if "cloture" in thing[0]:
		return false
	var is_tall: bool = "chene" in thing[0] or "sapin" in thing[0] or "ruine" in thing[0]
	if _get_gash_gap(Vector2(thing[1][0], thing[1][2])) < (TREE_TO_GASH_M if is_tall else LOW_TO_GASH_M):
		return true
	var model := _get_model(thing[0])
	var place: Transform3D = load("res://art/ile.gd").get_place(thing)
	var box: AABB = place * (model.mesh as Mesh).get_aabb()
	var inside := place.affine_inverse()
	for look: Array in _hole_looks:
		if box.intersects_segment(look[0], look[1]) and model.solid.intersect_segment(inside * look[0], inside * look[1]):
			return true
	return false
