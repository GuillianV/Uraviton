# Does the island touch the path, hide it, or catch a ball that falls? Prints the numbers and ends by itself.
# Started by espace/artiste/ile.py. Arguments: part=1/4, one share of the looks.
# temoin: a bush on the path, a tree that hides a ball in the air, and a sheet of lawn above the path, which must all be found.
extends Node3D

const BESIDE_M := 6.0  # a ball that leaves by an open edge falls 3 m within this
const NEAR_M := 0.3

var _level: Level
var _looks: RefCounted
var _ground: Array[TriangleMesh] = []
var _wrong := 0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	_level = Level.open("res://niveaux/tutoriel.json")
	_looks = load("res://ile_regards.gd").new(_level)
	var island: Node3D = load("res://art/ile.tscn").instantiate()
	add_child(island)
	var places: Dictionary = island.read()
	var things: Array = places.objets.duplicate()
	for rock: Array in places.rochers:
		things.append_array(rock[3])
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


## The lawn stays under the floor, and under the height where a ball counts as fallen, beside the open edges.
func _measure_ground() -> void:
	var over := INF
	var catches := {}
	for r in _level.roads.size():
		for slice: LevelRoad.Slice in _level.roads[r].slices:
			if not slice.has_floor:
				continue
			for part: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				over = minf(over, slice.place.y - _get_ground(slice.place + slice.right * slice.half_m * part))
			for side: float in [-1.0, 1.0]:
				if slice.point["gauche" if side < 0.0 else "droite"] == "mur":
					continue
				for out_m: float in [1.0, 2.0, 3.0, 4.0, 5.0, BESIDE_M]:
					var spot := slice.get_corner(side, out_m)
					if _get_ground(spot) > spot.y - slice.point.chute and _find_gap(spot) > 0.0:
						var key := "chemin %d, %s" % [r, "gauche" if side < 0.0 else "droite"]
						if key not in catches:
							catches[key] = []
						catches[key].append("%d m (à %d m du bord)" % [slice.at_m, out_m])
						break
	print("SOL %.2f m au plus près sous le chemin" % over)
	if over < 0.1:
		_wrong += 1
	for key: String in catches:
		print("SOL trop près d'un bord ouvert, %s : %s" % [key, ", ".join(catches[key])])


## Metres to the outside of the nearest path. Under 0: on it.
func _find_gap(spot: Vector3) -> float:
	var smallest := INF
	for road in _level.roads:
		for slice in road.slices:
			var away := spot - slice.place
			if slice.has_floor and absf(away.x) < 14.0 and absf(away.z) < 14.0 and absf(away.dot(slice.way)) < 0.6:
				smallest = minf(smallest, absf(away.dot(slice.right)) - slice.half_m - 0.6)
	return smallest


func _measure(thing: Dictionary) -> void:
	var gap := INF
	if not thing.name.begins_with("Terrain") and thing.name != "Lac":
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
