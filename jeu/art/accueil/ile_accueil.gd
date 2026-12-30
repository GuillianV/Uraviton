# The home island, dressed. All places come from Reperes (accueil/reperes.gd): move one there, everything here follows.
# set_stage(0): the first day. set_stage(1): the workshop is built, and the book of the feats is there as soon as one is won. How to use it: docs/artiste/accueil.md.
extends Node3D

const MAST := preload("res://art/arrivee.tscn")
const GROUND := preload("res://art/accueil/terre.tres")
const PAINT := preload("res://art/objets/objets.tres")
const CLOUD := preload("res://art/accueil/nuage.tres")
const CLOUD_SHADOW := preload("res://art/accueil/ombre_nuage.tres")

const ISLET_HALF := Vector2(2.2, 1.8)
const RING_M := 1.5
const STONE_M := Vector3(0.29, 0.25, 0.5)
const STONE_STEP_M := 0.62
const CLOUD_HEIGHT_M := 2.2
const CLOUD_SHADOW_SHIFT := Vector2(0.4, -0.57)  # metres on the sea for one metre of height, as the sun turns
const BOOK_SIZE := 1.07
const BOOK_TURNED_DEG := -9.0
const SHELF_BALL_M := 0.37
const SHOWN_BALL_M := 0.66
## From the marker of the workshop.
const SHELF: Array[Vector3] = [Vector3(-0.98, 0.92, -0.22), Vector3(0.0, 0.92, -0.22), Vector3(0.98, 0.92, -0.22), Vector3(-0.98, 1.44, -0.8), Vector3(0.0, 1.44, -0.8), Vector3(0.98, 1.44, -0.8)]
const PEDESTAL := Vector3(0.0, 1.4, 1.3)

## x, z, size. Far from the islet: they never hide it. The last seven of each are on the sides: only a wide screen shows them (M084).
const CLOUDS: Array[Array] = [
	[Vector3(3.6, -13.0, 1.6), Vector3(-5.4, -14.5, 1.7), Vector3(1.2, -17.5, 2.3), Vector3(-3.2, -21.0, 2.6), Vector3(4.4, -22.0, 2.6), Vector3(0.0, -28.0, 3.4), Vector3(-5.0, -31.0, 3.2), Vector3(6.0, -32.0, 3.2),
		Vector3(-11.5, -14.0, 2.1), Vector3(12.5, -17.0, 2.3), Vector3(-15.5, -25.0, 3.0), Vector3(16.0, -28.0, 3.2), Vector3(-15.0, -4.5, 1.9), Vector3(14.5, -5.0, 2.0), Vector3(-24.0, -36.0, 3.6)],
	[Vector3(-4.6, -19.0, 1.9), Vector3(-1.6, -24.0, 2.5), Vector3(4.2, -25.0, 2.3), Vector3(0.6, -31.0, 3.2), Vector3(-6.0, -31.0, 3.0), Vector3(6.0, -33.0, 3.0),
		Vector3(-12.0, -16.5, 2.2), Vector3(12.5, -19.5, 2.4), Vector3(-17.0, -28.0, 3.2), Vector3(17.0, -30.0, 3.2), Vector3(-15.5, -5.5, 2.0), Vector3(14.5, -6.5, 1.9), Vector3(25.0, -38.0, 3.6)],
]
## File, x, z, size, turned in degrees.
const DECOR: Array[Array] = [
	[
		["accueil/sapin_vert", -3.3, -3.4, 0.32, 20.0], ["ile/rocher_mousse", 3.75, -0.5, 0.29, 30.0], ["objets/buisson", -3.4, 0.6, 0.34, 0.0],
		["accueil/fleurs_blanches", -2.0, 2.2, 1.05, 0.0], ["accueil/fleurs_bleues", 2.4, 1.6, 1.0, 40.0],
		["objets/touffe", -2.6, -0.2, 0.6, 0.0], ["objets/touffe", 1.3, -4.0, 0.55, 70.0],
	],
	[
		# Behind the workshop, where the ball never goes. Nothing near the book: it would look like a part of it.
		["accueil/sapin_vert", -3.45, -5.5, 0.6, 0.0], ["accueil/sapin_vert", -2.05, -6.6, 0.5, 80.0], ["ile/fougere", -2.75, -4.9, 0.5, 30.0],
		# Along the edge.
		["ile/rocher_mousse", 4.4, -0.6, 0.42, 30.0], ["objets/rocher", 4.0, 0.65, 0.17, 80.0], ["objets/buisson", 4.35, -2.0, 0.42, 100.0],
		["objets/buisson", -4.35, 0.6, 0.48, 0.0], ["objets/rocher", -3.9, 1.75, 0.18, 200.0],
		# Low, on the lawn: the ball rolls through them.
		["accueil/fleurs_blanches", -2.6, 2.1, 1.1, 0.0], ["accueil/fleurs_bleues", -3.3, 1.35, 0.8, 200.0], ["accueil/fleurs_blanches", 1.75, -2.0, 0.75, 30.0],
		["ile/herbes_hautes", -2.1, 3.2, 0.42, 0.0], ["objets/touffe", 3.4, -0.3, 0.5, 0.0], ["objets/touffe", 1.9, 3.1, 0.5, 50.0],
		# On the beach.
		["objets/rocher", 5.7, 1.0, 0.24, 60.0], ["objets/rocher", -5.6, -1.4, 0.26, 10.0], ["objets/rocher", -3.1, 4.95, 0.2, 150.0],
	],
]
## The friends, three small balls beside the ring, from the second stage on: x and z of the middle of the group. Sizes and places of docs/ux/comptes_amis.md.
const FRIENDS_AT := Vector2(2.95, 1.2)
## Ball, from the middle of the group, radius.
const FRIENDS: Array[Array] = [["bleue", Vector2(-0.45, -0.1), 0.5], ["jaune", Vector2(0.47, -0.28), 0.42], ["ballon", Vector2(0.17, 0.56), 0.36]]
const FRIEND_SUNK := 0.96  # of its radius: it presses the grass a little
## Two tufts that would hide the friends: where they are without them, then with them. As in DECOR.
const TUFTS: Array[Array] = [
	[["accueil/fleurs_bleues", 2.6, 1.0, 1.0, 40.0], ["accueil/fleurs_blanches", 3.3, 1.7, 0.95, 90.0]],
	[["accueil/fleurs_bleues", 2.75, 2.85, 0.9, 40.0], ["accueil/fleurs_blanches", 3.45, -1.35, 0.85, 90.0]],
]
## Height of what stands on the beach.
const BEACH_M := 0.22
## The same at both stages, from the marker of the islet.
const ISLET_DECOR: Array[Array] = [["objets/chene", 1.4, -0.55, 0.44, 30.0], ["objets/rocher", -1.6, 0.45, 0.24, 200.0], ["accueil/fleurs_blanches", 1.55, 0.75, 0.6, 0.0]]
const ISLET_WAY_M := 1.15
const MAST_ROOM_M := 0.55  # no stone nearer to the mast

var _models := {}  # file -> {mesh, place}, while the island is built
var _shapes: Node3D
var _book: MeshInstance3D
var _balls: Node3D
var _tufts: MeshInstance3D  # both null at the first day
var _friends: Node3D
var _has_friends := false
var _feats := 0
var _shelf: Array[String] = []
var _shown := ""

@onready var _places: HomePlaces = $Reperes


func set_stage(stage: int) -> void:
	_places.set_stage(stage)
	if _shapes:
		_shapes.free()
	_shapes = Node3D.new()
	add_child(_shapes)
	var at := HomePlaces.STAGES[stage]
	var islet := _places.get_marker("ilot").position
	$Mer.material_override.set_shader_parameter("land", Vector4(at.middle.x, at.middle.y, at.half.x, at.half.y))
	$Mer.material_override.set_shader_parameter("islet", Vector4(islet.x, islet.z, ISLET_HALF.x, ISLET_HALF.y))
	_add_ground(at, islet)
	_add_objects(stage, islet)
	_add_clouds(CLOUDS[stage])
	var mast := MAST.instantiate()
	mast.transform = ($Reperes/Ilot1.transform * $Reperes/Ilot1/Mat.transform).scaled_local(Vector3.ONE * HomePlaces.MAST_SIZE)
	_shapes.add_child(mast)
	_book = null
	_balls = null
	_tufts = null
	_friends = null
	if stage > 0:
		_add_friends()
	show_feats(_feats)
	show_balls(_shelf, _shown)
	show_friends(_has_friends)
	_models.clear()


## The book is there from the first feat on, the same for one or for all. Never at the first day.
func show_feats(count: int) -> void:
	_feats = count
	if _book:
		_book.free()
		_book = null
	if _places.stage == 0 or count == 0:
		return
	var model := _open("accueil/livre")
	_book = MeshInstance3D.new()
	_book.mesh = model.mesh
	_book.material_override = PAINT
	_book.transform = _stand($Reperes/Arbre.position, BOOK_SIZE, BOOK_TURNED_DEG) * model.place
	_shapes.add_child(_book)


## The balls won, on the shelf, and the one shown on the round stand. Names of art/boules/boules.gd; "" shows none.
## The ball shown leaves its place on the shelf empty.
func show_balls(shelf: Array[String], shown: String) -> void:
	_shelf = shelf
	_shown = shown
	if _places.stage == 0:
		return
	if not _balls:
		_balls = Node3D.new()
		_balls.transform = $Reperes/Atelier.transform
		_shapes.add_child(_balls)
	for ball in _balls.get_children():
		ball.hide()
	for i in mini(shelf.size(), SHELF.size()):
		if shelf[i] != shown:
			_place_ball(shelf[i], SHELF[i], SHELF_BALL_M)
	if shown:
		_place_ball(shown, PEDESTAL, SHOWN_BALL_M)


## The three small balls of the friends. Hidden until this is called; never at the first day. All is made with the island: this only shows and hides.
## To call behind the loading screen, as show_balls: a ball that was never drawn takes time the first time.
func show_friends(is_shown: bool) -> void:
	_has_friends = is_shown
	if _friends:
		_friends.visible = is_shown
		_tufts.visible = not is_shown


## Made once for each ball, with the island. Then it only moves.
func _place_ball(id: String, place: Vector3, radius_m: float) -> void:
	if not _balls.has_node(id):
		_balls.add_child(_make_ball(id))
	var ball: MeshInstance3D = _balls.get_node(id)
	ball.show()
	ball.transform = _put_ball(place, radius_m)


func _make_ball(id: String) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 32
	shape.rings = 16
	made.name = id
	made.mesh = shape
	made.material_override = Balls.get_look(id)
	return made


func _put_ball(place: Vector3, radius_m: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0.5, 0.5, 0.25)).scaled(Vector3.ONE * radius_m * 2.0), place)


func _add_friends() -> void:
	_tufts = _add_shape(_join_tufts(TUFTS[0]))
	_friends = Node3D.new()
	_shapes.add_child(_friends)
	var moved := MeshInstance3D.new()
	moved.mesh = _join_tufts(TUFTS[1])
	_friends.add_child(moved)
	for row in FRIENDS:
		var ball := _make_ball(row[0])
		var at: Vector2 = FRIENDS_AT + row[1]
		ball.transform = _put_ball(Vector3(at.x, HomePlaces.GROUND_M + row[2] * FRIEND_SUNK, at.y), row[2])
		_friends.add_child(ball)


func _join_tufts(rows: Array) -> Mesh:
	var tool := SurfaceTool.new()
	for row in rows:
		_append(tool, row[0], _stand(Vector3(row[1], HomePlaces.GROUND_M, row[2]), row[3], row[4]))
	tool.set_material(PAINT)
	return tool.commit()


func _add_ground(at: Dictionary, islet: Vector3) -> void:
	var ground := HomeGround.new()
	var ring: Vector3 = $Reperes/Boule.position
	var road := _places.road
	var bridge_from := _get_road_m(at.north_m + 0.25)
	var bridge_to := _get_road_m(islet.z + 1.75)
	ground.add_land(Vector3(at.middle.x, HomePlaces.GROUND_M, at.middle.y), at.half, 0.42, 1.0 + _places.stage)
	ground.add_land(islet, ISLET_HALF, 0.35, 4.0)
	var width := func(at_m: float) -> float:
		return lerpf(HomePlaces.ROAD_WIDTH_M, HomePlaces.BRIDGE_WIDTH_M, smoothstep(bridge_from - 1.6, bridge_from, at_m))
	ground.add_way(road, 1.0, bridge_from - 0.3, width)
	var islet_way := _get_islet_way(road, bridge_to)
	ground.add_way(islet_way, 0.2, islet_way.get_baked_length(), func(_at_m: float) -> float: return ISLET_WAY_M)
	ground.add_bridge(road, bridge_from - 0.3, bridge_to + 0.2, HomePlaces.BRIDGE_WIDTH_M)
	ground.add_disc(ring, RING_M, HomeGround.Kind.RING, HomeGround.LIFT_M + 0.01)
	_add_stones(ground, ring, road, bridge_to, width)
	_add_islet_stones(ground, islet_way)
	_add_shape(ground.finish(GROUND))


func _add_stones(ground: HomeGround, ring: Vector3, road: Curve3D, length_m: float, width: Callable) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	for i in 16:
		var angle := TAU * (i + 0.5) / 16.0  # from the north, where the way leaves
		if angle > 0.6 and angle < TAU - 0.6:
			var out := Vector3.FORWARD.rotated(Vector3.UP, angle)
			_add_stone(ground, dice, ring + out * RING_M, out)
	for side: float in [-1.0, 1.0]:
		var at_m := 1.5
		while at_m < length_m:
			var right := HomeGround.get_right(road, at_m)
			_add_stone(ground, dice, road.sample_baked(at_m) + right * side * (width.call(at_m) / 2.0 + 0.11), right)
			at_m += STONE_STEP_M


func _add_islet_stones(ground: HomeGround, way: Curve3D) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var mast := _get_mast_foot()
	for side: float in [-1.0, 1.0]:
		var last := Vector3.INF
		for step in range(1, int(way.get_baked_length() / 0.05)):
			var right := HomeGround.get_right(way, step * 0.05)
			var place := way.sample_baked(step * 0.05) + right * side * (ISLET_WAY_M / 2.0 + 0.11)
			if place.distance_to(last) >= STONE_STEP_M and place.distance_to(mast) > MAST_ROOM_M:
				_add_stone(ground, dice, place, right)
				last = place


## From the end of the bridge to the foot of the mast: the road of the ball stops before.
func _get_islet_way(road: Curve3D, from_m: float) -> Curve3D:
	var way := Curve3D.new()
	var at_m := from_m
	while at_m < road.get_baked_length():
		way.add_point(road.sample_baked(at_m))
		at_m += 0.2
	var from := road.sample_baked(road.get_baked_length())
	for i in range(1, 6):
		way.add_point(from.lerp(_get_mast_foot(), i / 5.0))
	return way


func _get_mast_foot() -> Vector3:
	return $Reperes/Ilot1.transform * $Reperes/Ilot1/Mat.position


func _add_stone(ground: HomeGround, dice: RandomNumberGenerator, place: Vector3, across: Vector3) -> void:
	var turned := Basis(across, Vector3.UP, across.cross(Vector3.UP)).rotated(Vector3.UP, dice.randf_range(-0.09, 0.09))
	ground.add_stone(Transform3D(turned, place), STONE_M * Vector3(1.0, dice.randf_range(0.88, 1.0), dice.randf_range(0.88, 1.08)))


## All that never moves, in one mesh and one drawing for the phone: the objects share one paint.
func _add_objects(stage: int, islet: Vector3) -> void:
	var tool := SurfaceTool.new()
	var at := HomePlaces.STAGES[stage]
	for row in DECOR[stage]:
		var share: Vector2 = (Vector2(row[1], row[2]) - at.middle) / at.half
		_append(tool, row[0], _stand(Vector3(row[1], BEACH_M if share.length() > 1.06 else HomePlaces.GROUND_M, row[2]), row[3], row[4]))
	for row in ISLET_DECOR:
		_append(tool, row[0], _stand(islet + Vector3(row[1], 0.0, row[2]), row[3], row[4]))
	_append(tool, "accueil/planches" if stage == 0 else "accueil/atelier", $Reperes/Atelier.transform)
	tool.set_material(PAINT)
	_add_shape(tool.commit())


func _stand(place: Vector3, size: float, turned_deg: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turned_deg)).scaled(Vector3.ONE * size), place)


func _append(tool: SurfaceTool, file: String, place: Transform3D) -> void:
	var part := _open(file)
	tool.append_from(part.mesh, 0, place * part.place)


## The one mesh of a model, and its place in it.
func _open(file: String) -> Dictionary:
	if file not in _models:
		var model: Node3D = load("res://art/%s.glb" % file).instantiate()
		var part: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
		_models[file] = {"mesh": part.mesh, "place": part.transform}
		model.free()
	return _models[file]


func _add_shape(mesh: Mesh) -> MeshInstance3D:
	var shape := MeshInstance3D.new()
	shape.mesh = mesh
	_shapes.add_child(shape)
	return shape


func _add_clouds(clouds: Array) -> void:
	for model in 2:
		var file: String = ["accueil/nuage_long", "accueil/nuage_court"][model]
		var places: Array[Transform3D] = []
		var shadows: Array[Transform3D] = []
		for i in range(model, clouds.size(), 2):
			var cloud: Vector3 = clouds[i]
			var place := _stand(Vector3(cloud.x, CLOUD_HEIGHT_M, cloud.y), cloud.z, 180.0 * (i / 2 % 2))
			places.append(place)
			var shift := CLOUD_SHADOW_SHIFT * CLOUD_HEIGHT_M
			shadows.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.001, 1.0)) * place.basis, Vector3(cloud.x + shift.x, 0.06, cloud.y + shift.y)))
		var mesh: Mesh = _open(file).mesh
		for look in [_add_many(mesh, places, CLOUD), _add_many(mesh, shadows, CLOUD_SHADOW)]:
			look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_many(mesh: Mesh, places: Array[Transform3D], paint: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var look := MultiMeshInstance3D.new()
	look.multimesh = many
	look.material_override = paint
	_shapes.add_child(look)
	return look


## Where the road passes this z, in metres from its start.
func _get_road_m(z: float) -> float:
	var road := _places.road
	var at_m := 0.0
	while at_m < road.get_baked_length() and road.sample_baked(at_m).z > z:
		at_m += 0.05
	return at_m
