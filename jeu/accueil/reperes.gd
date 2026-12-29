# The places of the home island, at each stage. The island of the artist holds this scene: what is touched, the camera and the way of the ball all come from here.
# The sea is at 0. -z is the north, in front of the camera. How to use it: docs/developpeur/accueil.md.
@tool
class_name HomePlaces
extends Node3D

const GROUND_M := 1.35  # flat wherever the ball can go
const ISLET_M := 1.25
const BRIDGE_ARC_M := 0.2
const BALL_RADIUS_M := 0.78
const BALL_RADIUS_ON_ISLET_M := 0.55
const ROAD_WIDTH_M := 1.75
const BRIDGE_WIDTH_M := 1.15
const MAST_SIZE := 0.5  # of art/arrivee.tscn
const ROAD_STEPS := 12  # places between two points of the road
const JOIN_M := 2.5  # how far along the road the ball joins it
const WAY_STEPS := 12
const KEEP_IN_TRIES := 8
const BRIDGE_END_M := 1.75  # from the middle of the islet: the ball has arrived
const ROAD_HALF_M := 0.15  # how far from the middle of the road the ball can be where there is only the road: the bridge
const MOUTH_M := 1.2  # before the bridge, the way gets narrower: a ball that comes a little beside slides into it
const SHRINK_M := 2.0  # before the bridge, the ball begins to get smaller
const AIM_M := 2.5  # how far ahead on the road the help looks

## The places that have a level, each with its road.
const ISLETS: Array[String] = ["ilot"]
## middle, half: the land, an ellipse. room: the ellipse where the middle of the ball stays. north_m: the end of the land, where the bridge begins.
const STAGES: Array[Dictionary] = [
	{
		"middle": Vector2(0.0, -0.5), "half": Vector2(4.3, 4.9), "room": Vector2(3.1, 3.6), "north_m": -5.1,
		"atelier": Vector2(-2.55, -1.9), "atelier_deg": 14.0, "arbre": Vector2(2.4, -2.5), "ilot": Vector2(-1.0, -9.2),
	},
	{
		"middle": Vector2(0.0, -1.7), "half": Vector2(5.0, 6.6), "room": Vector2(3.8, 5.2), "north_m": -8.0,
		"atelier": Vector2(-2.95, -2.3), "atelier_deg": 21.8, "arbre": Vector2(2.85, -3.9), "ilot": Vector2(-1.4, -12.4),
	},
]
## What stands on each place, from its marker: a tap on the picture of this box touches the place.
const BOXES := {
	"atelier": [AABB(Vector3(-1.2, 0.0, -0.6), Vector3(2.4, 0.7, 1.2)), AABB(Vector3(-2.1, 0.0, -1.3), Vector3(4.2, 3.1, 3.5))],
	"arbre": [AABB(Vector3(-0.9, 0.0, -0.9), Vector3(1.8, 1.8, 1.8)), AABB(Vector3(-1.6, 0.0, -1.6), Vector3(3.2, 4.2, 3.2))],
	"ilot": [AABB(Vector3(-2.2, -0.9, -1.8), Vector3(4.4, 5.3, 3.6)), AABB(Vector3(-2.2, -0.9, -1.8), Vector3(4.4, 5.3, 3.6))],
}
## Where the ball cannot go: from the place, this far around, and as far as behind_m to the north, where it would be hidden.
const SOLIDS := {
	"atelier": [{"radius_m": 1.1, "behind_m": 0.0}, {"radius_m": 2.1, "behind_m": 3.5}],
	"arbre": [{"radius_m": 0.95, "behind_m": 1.2}, {"radius_m": 1.0, "behind_m": 4.0}],
}
## The rocks and the bushes at the edge of the grass, at each stage: x, z, radius.
const ROUNDS: Array[Array] = [
	[Vector3(3.75, -0.5, 0.55), Vector3(-3.4, 0.6, 0.5), Vector3(-3.3, -3.4, 0.5)],
	[Vector3(4.4, -0.6, 0.8), Vector3(4.35, -2.0, 0.65), Vector3(-4.35, 0.6, 0.7), Vector3(-3.9, 1.75, 0.3)],
]

var stage := 0
## By islet: from the ring of the ball to the foot of its mast, on the ground.
var roads := {}
## The one of the first islet, that the island draws.
var road: Curve3D:
	get:
		return roads[ISLETS[0]]


func _ready() -> void:
	set_stage(stage)


static func find_in(island: Node3D) -> HomePlaces:
	return island.find_children("*", "HomePlaces", true, false)[0]


func set_stage(value: int) -> void:
	stage = value
	var at := STAGES[stage]
	$Atelier.position = _on(at.atelier, GROUND_M)
	$Atelier.rotation_degrees.y = at.atelier_deg
	$Arbre.position = _on(at.arbre, GROUND_M)
	$Ilot1.position = _on(at.ilot, ISLET_M)
	for islet in ISLETS:
		roads[islet] = _make_road(at[islet], at.north_m)
	$Chemin.curve = road


func get_marker(place: String) -> Marker3D:
	return {"atelier": $Atelier, "arbre": $Arbre, "ilot": $Ilot1}[place]


func get_box(place: String) -> AABB:
	return BOXES[place][stage]


func get_ring() -> Vector3:
	return $Boule.global_position


func get_mast() -> Transform3D:
	return $Ilot1/Mat.global_transform


## The way of a ball that leaves from here: it joins the road without going through anything, then follows it to the mast.
func make_way(from: Vector2, islet: String) -> Curve3D:
	var road: Curve3D = roads[islet]
	var length_m := road.get_baked_length()
	var join_m := minf(road.get_closest_offset(_on(from, GROUND_M)) + JOIN_M, length_m)
	var frame := road.sample_baked_with_rotation(join_m)
	var to := Vector2(frame.origin.x, frame.origin.z)
	var ahead := -Vector2(frame.basis.z.x, frame.basis.z.z).normalized()
	var turn := to - ahead * from.distance_to(to) / 2.0
	var way := Curve3D.new()
	for i in WAY_STEPS:
		var share := float(i) / WAY_STEPS
		way.add_point(put_on_ground(keep_in(from.lerp(turn, share).lerp(turn.lerp(to, share), share))))
	while join_m < length_m:
		way.add_point(road.sample_baked(join_m))
		join_m += 0.25
	way.add_point(road.get_point_position(road.point_count - 1))
	return way


## The place nearest to this one where the ball can be: on the land, or on a road, bridge included. x, z.
func keep_in(place: Vector2) -> Vector2:
	var middle := _get_nearest_on_road(place, _find_road(place))
	var on_road := middle + (place - middle).limit_length(ROAD_HALF_M)
	if on_road.is_equal_approx(place):
		return place
	var on_land := _keep_on_land(place)
	return on_road if on_road.distance_to(place) < on_land.distance_to(place) else on_land


## False on a bridge and on an islet.
func is_on_land(place: Vector2) -> bool:
	return place.y > _get_bridge_start()


## The islet where this place is. Empty before the end of its bridge.
func find_islet(place: Vector2) -> String:
	var islet := _find_road(place)
	return islet if place.y <= STAGES[stage][islet].y + BRIDGE_END_M else ""


## Where the ball should head to be in the middle of the bridge: a point of the nearest road, further on.
func get_aim(place: Vector2) -> Vector2:
	var road: Curve3D = roads[_find_road(place)]
	var ahead := road.sample_baked(road.get_closest_offset(_on(place, GROUND_M)) + AIM_M)
	return Vector2(ahead.x, ahead.z)


func put_on_ground(place: Vector2) -> Vector3:
	return _on(place, _get_height(place.y, _get_bridge_start(), STAGES[stage][_find_road(place)].y + BRIDGE_END_M))


## Smaller and smaller on the way to the islet: the bridge is narrow.
func get_ball_radius(place: Vector2) -> float:
	var end: float = STAGES[stage][_find_road(place)].y + BRIDGE_END_M
	return lerpf(BALL_RADIUS_M, BALL_RADIUS_ON_ISLET_M, clampf(inverse_lerp(_get_bridge_start() + SHRINK_M, end, place.y), 0.0, 1.0))


func _get_bridge_start() -> float:
	return STAGES[stage].north_m + 0.25


## The islet whose road is the nearest.
func _find_road(place: Vector2) -> String:
	var found := ISLETS[0]
	for islet in ISLETS:
		if _get_nearest_on_road(place, islet).distance_to(place) < _get_nearest_on_road(place, found).distance_to(place):
			found = islet
	return found


func _get_nearest_on_road(place: Vector2, islet: String) -> Vector2:
	var nearest: Vector3 = roads[islet].get_closest_point(_on(place, GROUND_M))
	return Vector2(nearest.x, nearest.z)


func _keep_on_land(place: Vector2) -> Vector2:
	for i in KEEP_IN_TRIES:  # out of the tree may be out of the land, and back
		var kept := _keep_in_once(place)
		if kept.distance_to(place) < 0.001:
			return kept
		place = kept
	return place


func _keep_in_once(place: Vector2) -> Vector2:
	var at := STAGES[stage]
	for name: String in SOLIDS:
		var solid: Dictionary = SOLIDS[name][stage]
		var foot: Vector2 = at[name]
		place = _push_out(place, Geometry2D.get_closest_point_to_segment(place, foot, foot + Vector2(0.0, -solid.behind_m)), solid.radius_m)
	for solid: Vector3 in ROUNDS[stage]:
		place = _push_out(place, Vector2(solid.x, solid.y), solid.z)
	var share: Vector2 = (place - at.middle) / at.room
	if share.length() <= 1.0:
		return place
	var kept: Vector2 = at.middle + share.normalized() * at.room
	for islet in ISLETS:
		var in_mouth := _keep_in_mouth(place, islet)
		if in_mouth.distance_to(place) < kept.distance_to(place):
			kept = in_mouth
	return kept


## Between the land and the bridge, as wide as the bridge at one end and much wider at the other.
func _keep_in_mouth(place: Vector2, islet: String) -> Vector2:
	var end := _get_nearest_on_road(Vector2(STAGES[stage][islet].x, _get_bridge_start()), islet)
	var wide := ROAD_HALF_M + MOUTH_M
	var mouth := PackedVector2Array([end + Vector2(-ROAD_HALF_M, 0.0), end + Vector2(ROAD_HALF_M, 0.0), end + Vector2(wide, MOUTH_M), end + Vector2(-wide, MOUTH_M)])
	if Geometry2D.is_point_in_polygon(place, mouth):
		return place
	var kept := end
	for i in mouth.size():
		var side := Geometry2D.get_closest_point_to_segment(place, mouth[i], mouth[(i + 1) % mouth.size()])
		if side.distance_to(place) < kept.distance_to(place):
			kept = side
	return kept


func _push_out(place: Vector2, middle: Vector2, radius_m: float) -> Vector2:
	var reach := radius_m + BALL_RADIUS_M
	if place.distance_to(middle) >= reach:
		return place
	var out := (place - middle).normalized() if place.distance_to(middle) > 0.001 else Vector2.DOWN
	return middle + out * reach


func _make_road(islet: Vector2, north_m: float) -> Curve3D:
	var x := islet.x + 0.7
	var bridge_end := islet.y + BRIDGE_END_M
	var bridge_start := north_m + 0.25
	var flat := [
		Vector2(0.0, 0.8), Vector2(0.1, -1.4), Vector2(-0.2, north_m * 0.45), Vector2(x * 0.7, north_m * 0.75), Vector2(x, bridge_start),
		Vector2(x, bridge_end), Vector2(x, islet.y + 0.9), Vector2(islet.x + 0.25, islet.y + 0.35),
	]
	var made := Curve3D.new()
	for i in flat.size() - 1:
		var before: Vector2 = flat[maxi(i - 1, 0)]
		var after: Vector2 = flat[mini(i + 2, flat.size() - 1)]
		for step in ROAD_STEPS:
			var place: Vector2 = flat[i].cubic_interpolate(flat[i + 1], before, after, float(step) / ROAD_STEPS)
			made.add_point(_on(place, _get_height(place.y, bridge_start, bridge_end)))
	made.add_point(_on(flat[-1], ISLET_M))
	return made


func _get_height(z: float, bridge_start: float, bridge_end: float) -> float:
	var share := clampf(inverse_lerp(bridge_start, bridge_end, z), 0.0, 1.0)
	return lerpf(GROUND_M, ISLET_M, share) + BRIDGE_ARC_M * sin(PI * share)


func _on(place: Vector2, height_m: float) -> Vector3:
	return Vector3(place.x, height_m, place.y)
