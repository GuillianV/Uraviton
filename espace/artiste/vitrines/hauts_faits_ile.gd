# The home island with a second islet, a tree of feats on each, and buds for the feats not won yet. For the pictures of docs/artiste/hauts_faits only: nothing of it is in the game.
extends "res://art/accueil/ile_accueil.gd"

const ISLET_2 := Vector2(3.9, -13.4)
const ROAD_2: Array[Vector2] = [Vector2(-0.15, -3.4), Vector2(0.1, -4.7), Vector2(0.95, -6.2), Vector2(1.75, -7.5), Vector2(3.15, -11.7), Vector2(3.5, -12.5), Vector2(3.65, -13.05)]
const BRIDGE_2 := Vector2(-7.4, -11.7)  # z of its two ends
const BIG_TREE := Vector3(3.2, 1.35, -3.3)
const SMALL_TREE := Vector3(1.4, 0.0, -0.6)  # from the middle of its islet
const SMALL_SIZE := 0.56
const TREES: Array[String] = ["ile", "ilot1", "ilot2"]
## On the leaves: share of the half width, share of the height. In the order they are won.
const SPOTS: Array[Vector2] = [
	Vector2(0.0, 0.52), Vector2(-0.3, 0.7), Vector2(0.62, 0.52), Vector2(-0.6, 0.38), Vector2(0.3, 0.7), Vector2(0.3, 0.36),
	Vector2(0.0, 0.85), Vector2(-0.33, 0.52), Vector2(0.33, 0.53), Vector2(0.62, 0.36), Vector2(-0.64, 0.54), Vector2(-0.2, 0.36),
]
const PLACES := {"ile": 12, "ilot1": 11, "ilot2": 11}
const BIG_MEDAL := 0.78
const SMALL_MEDAL := 0.62
const BUD := Color("d3ea8c")
const BUD_TIP := Color("f4f6cf")
const BUD_FOOT := Color("3f8f35")
const BUD_LEAF := Color("6fb84a")
const SIDES := 12
const MORE_OUT_M := 0.07  # beyond the medals of the game: their edge went into the next leaves

var won := {"ile": 6, "ilot1": 5, "ilot2": 6}
## The last one won on this tree: larger, or a bud that opens (0 closed, 1 open).
var fresh_tree := ""
var fresh_size := 1.0
var fresh_opening := -1.0
var fresh_place := Transform3D.IDENTITY

## Only the big tree: seen from near, another one stands just behind it.
var alone := false
var has_buds := true

var _road_2: Curve3D
var _hung: Node3D
## Where each one hangs, tree by tree.
var hung_at := {}


func set_stage(stage: int) -> void:
	var sea: ShaderMaterial = $Mer.material_override.duplicate()
	var shader := Shader.new()
	shader.code = sea.shader.code.replace("varying vec2 place;", "uniform vec4 islet_2 = vec4(0.0);\nvarying vec2 place;") \
		.replace("float b = shore_m(place, islet);", "float b = min(shore_m(place, islet), shore_m(place, islet_2));")
	sea.shader = shader
	sea.set_shader_parameter("islet_2", Vector4(ISLET_2.x, ISLET_2.y, ISLET_HALF.x, ISLET_HALF.y))
	$Mer.material_override = sea
	_make_road_2()
	super(stage)


func show_feats(_count: int) -> void:
	if _hung:
		_hung.free()
	_hung = Node3D.new()
	add_child(_hung)
	for tree: String in TREES if not alone else ["ile"]:
		_dress(tree)


func get_tree_place(tree: String) -> Transform3D:
	var turned := {"ile": 35.0, "ilot1": 30.0, "ilot2": 100.0}
	var size: Vector3 = TREE[1] if tree == "ile" else Vector3.ONE * SMALL_SIZE
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turned[tree])).scaled(size), get_foot(tree))


func get_foot(tree: String) -> Vector3:
	match tree:
		"ile":
			return BIG_TREE
		"ilot1":
			return _places.get_marker("ilot").position + SMALL_TREE
	return Vector3(ISLET_2.x, HomePlaces.ISLET_M, ISLET_2.y) + SMALL_TREE


## Where the medals of this tree are looked at from.
func get_eye(tree: String) -> Vector3:
	return get_foot(tree) + (Vector3(-1.85, 7.25, 14.2) if tree == "ile" else Vector3(-1.4, 5.5, 10.8))


func _dress(tree: String) -> void:
	var mesh: Mesh = _open(TREE[0]).mesh
	_tree = mesh.generate_triangle_mesh()
	_tree_place = get_tree_place(tree)
	_tree_box = _tree_place * mesh.get_aabb()
	var size := BIG_MEDAL if tree == "ile" else SMALL_MEDAL
	var medals: Array[Transform3D] = []
	hung_at[tree] = []
	for i in PLACES[tree]:
		var place := _find_medal(SPOTS[i], get_eye(tree))
		place.origin += place.basis.z.normalized() * MORE_OUT_M
		hung_at[tree].append(place.origin)
		var is_fresh: bool = tree == fresh_tree and i == won[tree] - 1
		if is_fresh:
			fresh_place = place
		if i < won[tree] and not (is_fresh and fresh_opening >= 0.0):
			medals.append(place.scaled_local(Vector3.ONE * size * (fresh_size if is_fresh else 1.0)))
		elif has_buds:
			var opening := fresh_opening if is_fresh else 0.0
			if opening > 0.0:
				place.origin += place.basis.z.normalized() * 0.3  # its lower petals went into the leaves
			_add_bud(place, size * (1.4 if opening > 0.0 else 1.0), opening)
			if opening > 0.3:
				medals.append(place.scaled_local(Vector3.ONE * size * opening * 1.2))
	var look := _add_many(_open("accueil/medaille").mesh, medals, PAINT)
	look.reparent(_hung)


## A smooth drop held by five green leaves, its point up. Open, its petals lie around the medal.
func _add_bud(place: Transform3D, size: float, opening: float) -> void:
	var out := place.basis.z.normalized()
	var right := Vector3.UP.cross(out).normalized()
	var axis := (Vector3.UP + out * 0.35).normalized()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame := Basis(right, axis, right.cross(axis))
	var foot := place.origin - axis * 0.24 * size
	if opening <= 0.0:
		for side in SIDES:
			_add_strip(tool, func(along: float, across: float) -> Vector3: return _get_drop(along, (side + across) * TAU / SIDES, 0.0), 10, BUD, BUD_TIP)
		for leaf in 5:
			_add_strip(tool, func(along: float, across: float) -> Vector3:
				return _get_drop(along * 0.52, (leaf + 0.5 + (across - 0.5) * 1.04 * (1.0 - along * along)) * TAU / 5.0, 0.018), 6, BUD_FOOT, BUD_LEAF)
	else:
		frame = Basis(right, out.cross(right), out)
		foot = place.origin - out * 0.1
		for ring in 2:
			for petal in 6:
				var turn := Basis(Vector3.BACK, (petal + ring * 0.5) * TAU / 6.0) * Basis(Vector3.RIGHT, (1.0 - opening) * deg_to_rad(68.0))
				var long := 0.62 if ring == 0 else 0.55
				_add_strip(tool, func(along: float, across: float) -> Vector3:
					return turn * Vector3((across - 0.5) * 0.36 * pow(sin(PI * pow(along, 0.8)), 0.7), along * long, 0.05 * sin(PI * along) - ring * 0.03), 8, BUD if ring == 0 else BUD_LEAF, BUD_TIP if ring == 0 else BUD)
	tool.index()
	tool.generate_normals()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.9
	paint.metallic_specular = 0.1
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.emission_enabled = true
	paint.emission = Color(0.13, 0.15, 0.05)
	var bud := MeshInstance3D.new()
	bud.mesh = tool.commit()
	bud.material_override = paint
	bud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hung.add_child(bud)
	bud.transform = Transform3D(frame.scaled(Vector3.ONE * size), foot)
	if opening >= 1.0:
		_add_confetti(place, right, size)


func _get_drop(along: float, turn: float, more_m: float) -> Vector3:
	var radius := 0.2 * pow(sin(PI * pow(along, 0.68)), 0.75) + more_m
	return Vector3(sin(turn) * radius, along * 0.56, cos(turn) * radius)


## A band of faces from its foot to its point, two faces wide.
func _add_strip(tool: SurfaceTool, get_spot: Callable, rows: int, from: Color, to: Color) -> void:
	for row in rows:
		for column in 2:
			for corner: Vector2 in [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
				var along := (row + corner.y) / rows
				tool.set_color(from.lerp(to, smoothstep(0.35, 1.0, along)))
				tool.add_vertex(get_spot.call(along, (column + corner.x) / 2.0))


func _add_confetti(place: Transform3D, right: Vector3, size: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var out := place.basis.z.normalized()
	for i in 14:
		var bit := MeshInstance3D.new()
		var paper := BoxMesh.new()
		paper.size = Vector3(0.1, 0.16, 0.012)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = [Color("ffd23c"), Color("fff6df"), Color("2f7fd6")][i % 3]
		paint.roughness = 1.0
		paper.material = paint
		bit.mesh = paper
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hung.add_child(bit)
		var way := Vector2.from_angle(TAU * (i + dice.randf() * 0.6) / 14.0) * dice.randf_range(1.0, 1.35) * size
		bit.position = place.origin + right * way.x + Vector3.UP * (way.y + 0.12) + out * 0.45
		bit.rotation = Vector3(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.7, 0.7), dice.randf() * TAU)


func _make_road_2() -> void:
	_road_2 = Curve3D.new()
	for i in ROAD_2.size() - 1:
		var before := ROAD_2[maxi(i - 1, 0)]
		var after := ROAD_2[mini(i + 2, ROAD_2.size() - 1)]
		for step in 12:
			_road_2.add_point(_raise(ROAD_2[i].cubic_interpolate(ROAD_2[i + 1], before, after, step / 12.0)))
	_road_2.add_point(_raise(ROAD_2[-1]))


func _raise(flat: Vector2) -> Vector3:
	var share := clampf(inverse_lerp(BRIDGE_2.x, BRIDGE_2.y, flat.y), 0.0, 1.0)
	return Vector3(flat.x, lerpf(HomePlaces.GROUND_M, HomePlaces.ISLET_M, share) + HomePlaces.BRIDGE_ARC_M * sin(PI * share), flat.y)


func _find_m(road: Curve3D, z: float) -> float:
	var at_m := 0.0
	while at_m < road.get_baked_length() and road.sample_baked(at_m).z > z:
		at_m += 0.05
	return at_m


func _add_ground(at: Dictionary, islet: Vector3) -> void:
	var ground := HomeGround.new()
	var ring: Vector3 = $Reperes/Boule.position
	var islet_2 := Vector3(ISLET_2.x, HomePlaces.ISLET_M, ISLET_2.y)
	ground.add_land(Vector3(at.middle.x, HomePlaces.GROUND_M, at.middle.y), at.half, 0.42, 2.0)
	ground.add_land(islet, ISLET_HALF, 0.35, 4.0)
	ground.add_land(islet_2, ISLET_HALF, 0.35, 9.0)
	var ways := [[_places.road, 1.0, at.north_m + 0.25, islet.z + 1.75, _get_mast_foot()], [_road_2, 0.0, BRIDGE_2.x, BRIDGE_2.y, islet_2 + Vector3(-0.5, 0.0, -0.85)]]
	for i in 2:
		var road: Curve3D = ways[i][0]
		var from_m := _find_m(road, ways[i][2])
		var to_m := _find_m(road, ways[i][3])
		var wide: float = HomePlaces.ROAD_WIDTH_M if i == 0 else 1.45
		var width := func(at_m: float) -> float: return lerpf(wide, HomePlaces.BRIDGE_WIDTH_M, smoothstep(from_m - 1.6, from_m, at_m))
		ground.add_way(road, ways[i][1], from_m - 0.3, width)
		ground.add_bridge(road, from_m - 0.3, to_m + 0.2, HomePlaces.BRIDGE_WIDTH_M)
		var last := Curve3D.new()
		var at_m := to_m
		while at_m < road.get_baked_length():
			last.add_point(road.sample_baked(at_m))
			at_m += 0.2
		for step in range(1, 6):
			last.add_point(road.sample_baked(road.get_baked_length()).lerp(ways[i][4], step / 5.0))
		ground.add_way(last, 0.2, last.get_baked_length(), func(_at_m: float) -> float: return ISLET_WAY_M)
		_line_with_stones(ground, road, 1.5 if i == 0 else 0.4, to_m, width, ways[1 - i][0])
		_line_with_stones(ground, last, 0.1, last.get_baked_length() - 0.55, func(_at_m: float) -> float: return ISLET_WAY_M, null)
	ground.add_disc(ring, RING_M, HomeGround.Kind.RING, HomeGround.LIFT_M + 0.01)
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in 16:
		var angle := TAU * (i + 0.5) / 16.0
		if angle > 0.6 and angle < TAU - 0.6:
			var out := Vector3.FORWARD.rotated(Vector3.UP, angle)
			_add_stone(ground, dice, ring + out * RING_M, out)
	_add_shape(ground.finish(GROUND))


func _line_with_stones(ground: HomeGround, road: Curve3D, from_m: float, to_m: float, width: Callable, other: Curve3D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for side: float in [-1.0, 1.0]:
		var at_m := from_m
		while at_m < to_m:
			var right := HomeGround.get_right(road, at_m)
			var place: Vector3 = road.sample_baked(at_m) + right * side * (width.call(at_m) / 2.0 + 0.11)
			if not other or other.get_closest_point(place).distance_to(place) > (0.85 if other == _road_2 else 1.0):
				_add_stone(ground, dice, place, right)
			at_m += STONE_STEP_M


func _add_objects(stage: int, islet: Vector3) -> void:
	$Reperes/Arbre.position = BIG_TREE
	var tool := SurfaceTool.new()
	var at := HomePlaces.STAGES[stage]
	for row in DECOR[stage]:
		var spot := Vector3(row[1], HomePlaces.GROUND_M, row[2])
		if row[0] == "ile/souche_creuse" or _road_2.get_closest_point(spot).distance_to(spot) < 1.05:
			continue
		var share: Vector2 = (Vector2(row[1], row[2]) - at.middle) / at.half
		_append(tool, row[0], _stand(Vector3(row[1], BEACH_M if share.length() > 1.06 else HomePlaces.GROUND_M, row[2]), row[3], row[4]))
	for middle: Vector3 in [islet, Vector3(ISLET_2.x, HomePlaces.ISLET_M, ISLET_2.y)]:
		for row in ISLET_DECOR.slice(1):
			_append(tool, row[0], _stand(middle + Vector3(row[1], 0.0, row[2]), row[3], row[4]))
	_append(tool, "accueil/atelier", $Reperes/Atelier.transform)
	for tree: String in TREES if not alone else ["ile"]:
		_append(tool, TREE[0], get_tree_place(tree))
	tool.set_material(PAINT)
	_add_shape(tool.commit())
	var mast := MAST.instantiate()
	mast.transform = Transform3D(Basis.from_scale(Vector3.ONE * HomePlaces.MAST_SIZE), Vector3(ISLET_2.x - 0.5, HomePlaces.ISLET_M, ISLET_2.y - 0.85))
	_shapes.add_child(mast)
