# Does the island touch the path, hide it, or catch a ball that falls? Prints the numbers and ends by itself.
# Started by espace/artiste/ile.py. Arguments: part=1/4, one share of the looks. sol: only the list of things, with their feet on the ground.
# temoin: a bush on the path and a sheet of lawn above it, which must both be found.
extends Node3D

const CAMERA_BACK_M := 7.0
const CAMERA_UP_M := 3.5
const AHEAD_M: Array[float] = [0.0, 4.0, 8.0, 12.0, 16.0]
const TURNS_DEG: Array[float] = [-25.0, 0.0, 25.0]
const BESIDE_M := 6.0  # a ball that leaves by an open edge falls 3 m within this
const NEAR_M := 0.3
const SUNK_M := 0.04

var _level: Level
var _ground: Array[TriangleMesh] = []
var _wrong := 0


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	_level = Level.open("res://niveaux/tutoriel.json")
	var island: Node3D = load("res://art/ile.tscn").instantiate()
	add_child(island)
	var solids: Array[Dictionary] = []  # name, mesh to look through, where it stands
	var triangles := 0
	var shown := 0
	for look: GeometryInstance3D in island.find_children("*", "GeometryInstance3D", true, false):
		shown += 1
		if look is MeshInstance3D:
			var solid: TriangleMesh = look.mesh.generate_triangle_mesh()
			if look.name.begins_with("Terrain"):
				_ground.append(solid)
			solids.append({"name": look.name, "mesh": look.mesh, "solid": solid, "at": look.global_transform})
			triangles += look.mesh.get_faces().size() / 3
		elif look is MultiMeshInstance3D:
			var solid: TriangleMesh = look.multimesh.mesh.generate_triangle_mesh()
			for thing: Array in island.THINGS:  # without a screen, Godot forgets where a MultiMesh puts its copies
				if thing[0].get_file() != look.name:
					continue
				solids.append({"name": look.name, "mesh": look.multimesh.mesh, "solid": solid, "at": island.get_place(thing)})
				triangles += look.multimesh.mesh.get_faces().size() / 3
	if "sol" in words:
		for thing: Array in island.THINGS:
			var y := _get_lowest(thing)
			print('\t["%s", Vector3(%.1f, %.2f, %.1f), %.1f, %s],' % [thing[0], thing[1].x, y, thing[1].z, thing[2], thing[3]])
		get_tree().quit()
		return
	if "temoin" in words:
		var bush: Mesh = load("res://art/objets/buisson.glb").instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
		solids.append({"name": "TEMOIN", "mesh": bush, "solid": bush.generate_triangle_mesh(), "at": Transform3D(Basis.IDENTITY, _level.roads[0].get_place(100.0))})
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
		var bodies := island.find_children("*", "CollisionObject3D", true, false).size() + island.find_children("*", "CollisionShape3D", true, false).size()
		_wrong += bodies
		print("ILE %d objets affichés (%d dessins : un modèle répété n'en fait qu'un), %d triangles, %d contact" % [solids.size(), shown, triangles, bodies])
		_measure_ground()
		for thing: Array in island.THINGS:
			var y := _get_lowest(thing)
			if absf(y - thing[1].y) > 0.02:
				_wrong += 1
				print("%s %s : pied à %.2f, sol à %.2f" % [thing[0], thing[1], thing[1].y, y])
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


## The lowest ground under the foot, a little less: nothing floats.
func _get_lowest(thing: Array) -> float:
	var model: Node3D = load("res://art/%s.glb" % thing[0]).instantiate()
	var faces: PackedVector3Array = model.find_children("*", "MeshInstance3D", true, false)[0].mesh.get_faces()
	model.free()
	var place: Transform3D = load("res://art/ile.gd").get_place(thing)
	var y := INF
	for i in range(0, faces.size(), 5):
		if faces[i].y < 0.1:
			y = minf(y, _get_ground(place * faces[i]))
	return snappedf(y - SUNK_M, 0.01)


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
	var box: AABB = thing.at * thing.mesh.get_aabb()
	if not thing.name.begins_with("Terrain"):
		var faces: PackedVector3Array = thing.mesh.get_faces()
		for i in range(0, faces.size(), 2):
			var spot: Vector3 = thing.at * faces[i]
			if spot.y > -0.6:
				gap = minf(gap, _find_gap(spot))
	var hidden := PackedStringArray()
	var inside: Transform3D = thing.at.affine_inverse()
	box = box.grow(0.1)
	for r in _level.roads.size():
		var road := _level.roads[r]
		var at_m := 0.0
		while at_m < road.slices[-1].at_m:
			var ball := road.get_place(at_m) + Vector3.UP * Level.BALL_RADIUS_M
			var way := road.slices[road.find_slice(at_m)].way
			for degrees in TURNS_DEG:
				var eye := ball - way.rotated(Vector3.UP, deg_to_rad(degrees)) * CAMERA_BACK_M + Vector3.UP * CAMERA_UP_M
				for ahead_m in AHEAD_M:
					var seen := road.get_place(minf(at_m + ahead_m, road.slices[-1].at_m)) + Vector3.UP * 0.3
					if box.intersects_segment(eye, seen) and thing.solid.intersect_segment(inside * eye, inside * seen):
						hidden.append("%d:%d m, caméra %d°, +%d m" % [r, at_m, degrees, ahead_m])
			at_m += 2.0
	if hidden or gap < NEAR_M:
		if hidden or gap < 0.0:
			_wrong += 1
		print("%s %s : %.2f m du bord, %d regards cachés %s" % [thing.name, thing.at.origin.round(), gap, hidden.size(), "; ".join(hidden.slice(0, 4))])
