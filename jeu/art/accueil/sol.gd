# Builds the ground of the home island as one mesh: land, way, bridge, stones. Metres, y up, the sea at 0.
# What a triangle is made of is in UV.y (terre.gdshader), so the whole ground is one drawing for the phone.
class_name HomeGround
extends RefCounted

enum Kind { LAWN, EARTH, SAND, WAY_LIGHT, WAY_DARK, RING, SLAB_LIGHT, SLAB_DARK, STONE, SOIL }

const SIDES := 64
const FLAT := -1  # smooth group of what keeps its edges
const LIFT_M := 0.02  # of what is drawn on the lawn
const STONE_BEVEL_M := 0.05
const STRIPE_M := 1.1
const SLAB_M := 0.55
const TURN_M := 0.6  # the heading of the road is taken over this far on both sides: it wobbles from one point to the next

var _tool := SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


func finish(material: Material) -> ArrayMesh:
	_tool.generate_normals()
	_tool.set_material(material)
	return _tool.commit()


## An uneven ellipse: flat lawn, round lip, low cliff of earth, beach that goes under the sea.
func add_land(middle: Vector3, half: Vector2, cliff_foot_m: float, seed_value: float) -> void:
	# How far out of the edge, how high, and what goes from the ring before to this one.
	var rings := [
		[-0.45, middle.y, Kind.LAWN, 1], [-0.2, middle.y - 0.015, Kind.LAWN, 1], [-0.07, middle.y - 0.06, Kind.LAWN, 1], [0.0, middle.y - 0.16, Kind.LAWN, 1],
		[-0.05, middle.y - 0.2, Kind.EARTH, FLAT], [0.05, lerpf(middle.y, cliff_foot_m, 0.6), Kind.EARTH, FLAT], [0.12, cliff_foot_m, Kind.EARTH, FLAT],
		[1.0, 0.1, Kind.SAND, 2], [2.0, -0.4, Kind.SAND, 2],
	]
	for i in SIDES:
		var a := TAU * i / SIDES
		var b := TAU * (i + 1) / SIDES
		_triangle([middle, _edge(middle, half, a, rings[0], seed_value), _edge(middle, half, b, rings[0], seed_value)], Vector3.UP, Kind.LAWN, 1)
		var out := Vector3(cos((a + b) / 2.0), 0.4, sin((a + b) / 2.0))
		for k in range(1, rings.size()):
			var depths := [middle.y - rings[k - 1][1], middle.y - rings[k][1]]
			_quad(_edge(middle, half, a, rings[k - 1], seed_value), _edge(middle, half, b, rings[k - 1], seed_value),
				_edge(middle, half, b, rings[k], seed_value), _edge(middle, half, a, rings[k], seed_value), out, rings[k][2], rings[k][3], depths)


func add_disc(middle: Vector3, radius_m: float, kind: Kind, lift_m := LIFT_M) -> void:
	var up := middle + Vector3.UP * lift_m
	for i in 32:
		_triangle([up, up + Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 32.0) * radius_m, up + Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 32.0) * radius_m], Vector3.UP, kind, FLAT)


## The way on the ground, in stripes of two greens. width: metres at a distance along the road.
func add_way(road: Curve3D, from_m: float, to_m: float, width: Callable) -> void:
	var steps := ceili((to_m - from_m) / (STRIPE_M / 4.0))
	for i in steps:
		var a_m := lerpf(from_m, to_m, float(i) / steps)
		var b_m := lerpf(from_m, to_m, float(i + 1) / steps)
		var up := Vector3.UP * LIFT_M
		_quad(_beside(road, a_m, -width.call(a_m) / 2.0) + up, _beside(road, a_m, width.call(a_m) / 2.0) + up,
			_beside(road, b_m, width.call(b_m) / 2.0) + up, _beside(road, b_m, -width.call(b_m) / 2.0) + up, Vector3.UP, Kind.WAY_LIGHT if (i / 4) % 2 else Kind.WAY_DARK, FLAT)


## Slabs on an arch of stone. The top is at the height of the road.
func add_bridge(road: Curve3D, from_m: float, to_m: float, width_m: float) -> void:
	var steps := ceili((to_m - from_m) / SLAB_M)
	var half_m := width_m / 2.0 + 0.2  # the white stones stand on it
	for i in steps:
		var a_m := lerpf(from_m, to_m, float(i) / steps)
		var b_m := lerpf(from_m, to_m, float(i + 1) / steps)
		var kind := Kind.SLAB_LIGHT if i % 2 else Kind.SLAB_DARK
		var up := Vector3.UP * LIFT_M
		var tops := [_beside(road, a_m, -half_m) + up, _beside(road, a_m, half_m) + up, _beside(road, b_m, half_m) + up, _beside(road, b_m, -half_m) + up]
		var downs: Array[Vector3] = []
		for k in 4:
			var share := absf(2.0 * (i + (1 if k > 1 else 0)) / steps - 1.0)
			downs.append(tops[k] + Vector3.DOWN * (0.3 + 1.5 * pow(share, 3.0)))
		_quad(tops[0], tops[1], tops[2], tops[3], Vector3.UP, kind, FLAT)
		_quad(downs[0], downs[1], downs[2], downs[3], Vector3.DOWN, Kind.SLAB_DARK, FLAT)
		for side: Array in [[0, 3], [1, 2]]:
			var out: Vector3 = tops[side[0]] - tops[1 - side[0]]
			_quad(tops[side[0]], tops[side[1]], downs[side[1]], downs[side[0]], out, Kind.SLAB_DARK, FLAT)


## A white stone with cut edges, its foot at the place.
func add_stone(place: Transform3D, size: Vector3) -> void:
	var half := Vector3(size.x / 2.0, size.y, size.z / 2.0)
	var cut := Vector3(half.x - STONE_BEVEL_M, half.y - STONE_BEVEL_M, half.z - STONE_BEVEL_M)
	# Eight points around: at the foot, under the edge, then four on the top.
	var foot: Array[Vector3] = []
	var brow: Array[Vector3] = []
	var top: Array[Vector3] = []
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		var ends := [Vector2(half.x, cut.z), Vector2(cut.x, half.z)]
		if corner.x * corner.y < 0.0:
			ends.reverse()
		for end: Vector2 in ends:
			foot.append(place * Vector3(end.x * corner.x, -0.05, end.y * corner.y))
			brow.append(place * Vector3(end.x * corner.x, cut.y, end.y * corner.y))
			top.append(place * Vector3(cut.x * corner.x, half.y, cut.z * corner.y))
	var middle := place * Vector3(0.0, half.y / 2.0, 0.0)
	for i in 8:
		var j := (i + 1) % 8
		var out := (foot[i] + brow[j]) / 2.0 - middle
		_quad(foot[i], foot[j], brow[j], brow[i], out, Kind.STONE, FLAT)
		if i % 2:
			_quad(brow[i], brow[j], top[j], top[i], out + Vector3.UP * size.y, Kind.STONE, FLAT)
		else:
			_triangle([brow[i], brow[j], top[i]], out + Vector3.UP * size.y, Kind.STONE, FLAT)
	_quad(top[0], top[2], top[4], top[6], Vector3.UP, Kind.STONE, FLAT)


## Beside the road, at a distance along it. right_m: metres to the right, seen from the start.
static func _beside(road: Curve3D, at_m: float, right_m: float) -> Vector3:
	return road.sample_baked(at_m) + get_right(road, at_m) * right_m


static func get_right(road: Curve3D, at_m: float) -> Vector3:
	var ahead := road.sample_baked(at_m + TURN_M) - road.sample_baked(at_m - TURN_M)
	return ahead.cross(Vector3.UP).normalized()


func _edge(middle: Vector3, half: Vector2, angle: float, ring: Array, seed_value: float) -> Vector3:
	var wave := 1.03 + 0.024 * sin(angle * 3.0 + seed_value) + 0.018 * sin(angle * 5.0 + seed_value * 2.3) + 0.012 * sin(angle * 11.0 + seed_value)
	var out: float = ring[0]
	return Vector3(middle.x + cos(angle) * (half.x * wave + out), ring[1], middle.z + sin(angle) * (half.y * wave + out))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, kind: Kind, group: int, depths := [0.0, 0.0]) -> void:
	_triangle([a, b, c], out, kind, group, [depths[0], depths[0], depths[1]])
	_triangle([a, c, d], out, kind, group, [depths[0], depths[1], depths[1]])


## The side seen is the one that looks to out.
func _triangle(points: Array, out: Vector3, kind: Kind, group: int, depths := [0.0, 0.0, 0.0]) -> void:
	var is_turned: bool = (points[2] - points[0]).cross(points[1] - points[0]).dot(out) < 0.0
	for i: int in ([0, 2, 1] if is_turned else [0, 1, 2]):
		_tool.set_smooth_group(group)
		_tool.set_uv(Vector2(depths[i], kind))
		_tool.add_vertex(points[i])
