# Is the island one piece, under the path, and does nothing touch or hide the path? Prints the numbers and ends by itself.
# Started by espace/artiste/ile.py. Arguments: part=1/4, one share of the looks.
# temoin: a bush on the path, a tree that hides a ball in the air, and a sheet of lawn above the path, which must all be found.
extends Node3D

const NEAR_M := 0.3
const CALM_M := 6.0  # farther from the path than this, the land may go up a little: 0.3 m for each metre

var _level: Level
var _looks: RefCounted
var _ground: Array[TriangleMesh] = []
var _rocks: TriangleMesh  # steps of rock laid over the lawn
var _wrong := 0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	_level = Level.open("res://niveaux/tutoriel.json")
	_looks = load("res://ile_regards.gd").new(_level)
	var island: Node3D = load("res://art/ile.tscn").instantiate()
	add_child(island)
	var places: Dictionary = island.read() if island.has_method("read") else {"objets": []}  # the bare land
	var things: Array = places.objets.duplicate()
	var solids: Array[Dictionary] = []  # name, mesh to look through, where it stands
	var triangles := 0
	var shown := 0
	var copies := 0
	for look: GeometryInstance3D in island.find_children("*", "GeometryInstance3D", true, false):
		shown += 1
		if look is MeshInstance3D:
			var solid: TriangleMesh = look.mesh.generate_triangle_mesh()
			if look.name.begins_with("Terrain"):
				_ground.append(solid)
			if look.name == "TerrainRochers":
				_rocks = solid
			solids.append({"name": look.name, "mesh": look.mesh, "solid": solid, "at": look.global_transform})
			triangles += look.mesh.get_faces().size() / 3
		elif look is MultiMeshInstance3D:
			copies += look.multimesh.instance_count
	if copies != things.size():
		_wrong += 1
		print("ILE %d objets dans le fichier, %d affichés" % [things.size(), copies])
	var meshes := {}
	for thing: Array in things:  # without a screen, Godot forgets where a MultiMesh puts its copies: read from the file
		if thing[0] not in meshes:
			var mesh: Mesh = load("res://art/%s.glb" % thing[0]).instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
			meshes[thing[0]] = [mesh, mesh.generate_triangle_mesh()]
		solids.append({"name": thing[0], "mesh": meshes[thing[0]][0], "solid": meshes[thing[0]][1], "at": island.get_place(thing)})
		triangles += meshes[thing[0]][0].get_faces().size() / 3
	if "temoin" in words:
		var bush: Mesh = load("res://art/objets/buisson.glb").instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
		solids.append({"name": "TEMOIN au sol", "mesh": bush, "solid": bush.generate_triangle_mesh(), "at": Transform3D(Basis.IDENTITY, _level.roads[0].get_place(100.0))})
		solids.append({"name": "TEMOIN en vol", "mesh": bush, "solid": bush.generate_triangle_mesh(), "at": Transform3D(Basis.IDENTITY, _level.roads[0].get_place(80.0) + Vector3.UP * 9.0)})
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(20, 4)
		sheet.center_offset = _level.roads[0].get_place(190.0) + Vector3.UP * 0.1
		_ground.append(sheet.generate_triangle_mesh())
	var part := 0
	var parts := 1
	for word in words:
		if word.begins_with("part="):
			part = int(word.trim_prefix("part=").get_slice("/", 0))
			parts = int(word.get_slice("/", 1))
	if part == 0:
		for thing: Array in things:
			if _looks.is_in_flight(meshes[thing[0]][0], island.get_place(thing)):
				_wrong += 0 if "cassee" in thing[0] else 1  # the signs of the yellow hole stay
				print("ILE dans le couloir du grand vol : %s %s" % [thing[0], thing[1]])
		var bodies := island.find_children("*", "CollisionObject3D", true, false).size() + island.find_children("*", "CollisionShape3D", true, false).size()
		_wrong += bodies
		print("ILE %d objets posés, %d dessins (un modèle répété n'en fait qu'un par morceau d'île), %d triangles, %d contact, %d regards" % [things.size(), shown, triangles, bodies, _looks.count()])
		_measure_ground()
		_measure_land()
		for thing: Array in places.objets:
			_measure_foot(thing, meshes[thing[0]][0], island.get_place(thing))
	for i in solids.size():
		if i % parts == part:
			_measure(solids[i])
	print("ILE %s" % ("À REVOIR" if _wrong else "BON"))
	get_tree().quit(1 if _wrong else 0)


func _get_ground(at: Vector3) -> float:
	var highest := -INF
	for piece in _ground:
		var hit := piece.intersect_segment(Vector3(at.x, 30, at.z), Vector3(at.x, -30, at.z))
		if hit:
			highest = maxf(highest, hit.position.y)
	return highest


## The whole foot is on the ground or a little in it: nothing floats.
func _measure_foot(thing: Array, mesh: Mesh, place: Transform3D) -> void:
	var over := -INF
	for spot in mesh.get_faces():
		if spot.y < 0.02:
			over = maxf(over, (place * spot).y - _get_ground(place * spot))
	if over > 0.05:
		_wrong += 1
		print("SOL %s %s : un pied %.2f m au-dessus du sol" % [thing[0], thing[1], over])


## The lawn stays under the floor. In a hole, the ground is lower than the height where a ball counts as fallen.
func _measure_ground() -> void:
	var over := INF
	var deep := INF
	for road in _level.roads:
		for slice: LevelRoad.Slice in road.slices:
			for part: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				var gap := slice.place.y - _get_ground(slice.place + slice.right * slice.half_m * part)
				if slice.has_floor:
					over = minf(over, gap)
				elif absf(part) < 1.0 and not _is_floor_near(slice.place):
					deep = minf(deep, gap - slice.point.chute)
	print("SOL %.2f m au plus près sous le chemin ; au fond des trous, %.2f m plus bas que la hauteur où une chute compte" % [over, deep])
	if over < 0.1 or deep < 0.0:
		_wrong += 1


## Within 1.5 m of a lip: there the ground is the wall of the hole.
func _is_floor_near(spot: Vector3) -> bool:
	return _level.roads.any(func(road: LevelRoad) -> bool: return road.slices.any(func(slice: LevelRoad.Slice) -> bool: return slice.has_floor and slice.place.distance_to(spot) < 1.5))


## The land is one single piece. Beside the path it is never higher than the nearest floor; farther, knolls are small. Whether they hide the way is measured with the looks.
func _measure_land() -> void:
	var piece_of := {}  # corner -> next corner of its piece
	var find := func(corner: Vector3) -> Vector3:
		while piece_of[corner] != corner:
			piece_of[corner] = piece_of[piece_of[corner]]
			corner = piece_of[corner]
		return corner
	var highest := -INF
	var where := Vector3.ZERO
	var spots := {}
	var edges := {}  # of the steps of rock -> how many faces hold it
	for land in _ground:
		var faces := land.get_faces()
		for i in range(0, faces.size(), 3):
			if absf((faces[i + 1] - faces[i]).cross(faces[i + 2] - faces[i]).normalized().y) < 0.001:
				continue  # hung straight down on the side of the path, beside a gash: not land
			for k in 3:
				var corner := faces[i + k].snappedf(0.01)
				spots[corner] = true
				if land == _rocks:
					var ends := [corner, faces[i + (k + 1) % 3].snappedf(0.01)]
					ends.sort()
					edges[ends] = edges.get(ends, 0) + 1
					continue
				piece_of.get_or_add(corner, corner)
				piece_of[find.call(corner)] = find.call(faces[i].snappedf(0.01))
	var pieces := {}
	for corner: Vector3 in piece_of:
		pieces[find.call(corner)] = true
	for spot: Vector3 in spots:
		var floors: Array[Vector2] = []  # metres to the path, its height
		var nearest := INF
		for road in _level.roads:
			for i in range(0, road.slices.size(), 2):
				var slice := road.slices[i]
				if slice.has_floor:
					floors.append(Vector2(maxf(Vector2(spot.x - slice.place.x, spot.z - slice.place.z).length() - slice.half_m, 0.0), slice.place.y))
					nearest = minf(nearest, floors[-1].x)
		var floor_y := -INF
		for near in floors:
			if near.x < nearest + 1.0:  # a high lip and a low landing are neighbours
				floor_y = maxf(floor_y, near.y)
		var over := spot.y - floor_y - 0.3 * maxf(nearest - CALM_M, 0.0)
		if over > highest:
			highest = over
			where = spot
	print("SOL terre en %d morceau(x) ; au plus haut, %.2f m par rapport à ce qui est permis (le chemin le plus proche ; à plus de 6 m, 0,3 m de plus par mètre), en %s" % [pieces.size(), highest, where.round()])
	var least := INF  # an open edge is a foot: under the lawn
	for ends: Array in edges:
		if edges[ends] == 1:
			for end: Vector3 in ends:
				if _get_ground(end) - end.y < least:
					least = _get_ground(end) - end.y
					where = end
	print("SOL marches de roche : pied à %.2f m au moins sous la pelouse, en %s" % [least, where.round()])
	if least < 0.1 or pieces.size() != 1 or highest > 0.3:
		_wrong += 1


func _measure(thing: Dictionary) -> void:
	var gap := INF
	if not thing.name.begins_with("Terrain") and thing.name not in ["Lac", "Mer"]:
		var spots := PackedVector3Array()
		var reach := 0.0
		for corner: Vector3 in thing.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var spot: Vector3 = thing.at * corner
			if spot.y > -0.6:
				spots.append(spot)
				reach = maxf(reach, Vector2(spot.x - thing.at.origin.x, spot.z - thing.at.origin.z).length())
		gap = _looks.find_gap(spots, thing.at.origin, reach)
	var hidden: PackedStringArray = _looks.find_hidden(thing.mesh, thing.solid, thing.at)
	if hidden or gap < NEAR_M:
		if hidden or gap < 0.0:
			_wrong += 1
		print("ILE %s %s : %.2f m du bord, %d regards cachés %s" % [thing.name, thing.at.origin.round(), gap, hidden.size(), "; ".join(hidden.slice(0, 4))])
