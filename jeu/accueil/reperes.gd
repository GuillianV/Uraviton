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
const LEAVE_M := 1.5  # how far on the land a ball that comes from another islet turns to its own road
const WAY_STEPS := 12
const KEEP_IN_TRIES := 8
const BRIDGE_END_M := 1.75  # from the middle of the islet: the ball has arrived
const BRIDGE_SIDE_M := 0.7  # the same, to the east: the middle of its bridge
const ROAD_HALF_M := 0.15  # how far from the middle of the road the ball can be where there is only the road: the bridge
const MOUTH_M := 1.2  # before the bridge, the way gets narrower: a ball that comes a little beside slides into it
const ISLET_MOUTH := Vector2(0.6, 1.0)  # the same on the islet, to leave it: how much wider on each side, how far
const ISLET_ROOM := Vector2(1.5, 1.1)  # from its middle: the ellipse where the middle of the ball stays
const SHRINK_M := 2.0  # before the bridge, the ball begins to get smaller
const AIM_M := 2.5  # how far ahead on the road the help looks

## The places that have a level, each with its road.
const ISLETS: Array[String] = ["ilot"]
## arbre: where the book of the feats stands, open on its stump. Its name is older than the book. Nothing is there the first day.
## amis: the three balls of the friends, FRIENDS_AT of the island. There only once the page around the game has answered (has_friends).
## middle, half: the land, an ellipse. room: the ellipse where the middle of the ball stays. north_m: the end of the land, where the bridge begins.
const STAGES: Array[Dictionary] = [
	{
		"middle": Vector2(0.0, -0.5), "half": Vector2(4.3, 4.9), "room": Vector2(3.1, 3.6), "north_m": -5.1,
		"atelier": Vector2(-2.55, -1.9), "atelier_deg": 14.0, "amis": Vector2(2.95, 1.2), "arbre": Vector2(2.4, -2.5), "ilot": Vector2(-1.0, -9.2),
	},
	{
		"middle": Vector2(0.0, -1.7), "half": Vector2(5.0, 6.6), "room": Vector2(3.8, 5.2), "north_m": -8.0,
		"atelier": Vector2(-2.95, -2.3), "atelier_deg": 21.8, "amis": Vector2(2.95, 1.2), "arbre": Vector2(2.85, -3.9), "ilot": Vector2(-1.4, -12.4),
	},
]
## What stands on each place, from its marker: a tap on the picture of this box touches the place.
const BOXES := {
	"atelier": [AABB(Vector3(-1.2, 0.0, -0.6), Vector3(2.4, 0.7, 1.2)), AABB(Vector3(-2.1, 0.0, -1.3), Vector3(4.2, 3.1, 3.5))],
	"arbre": [AABB(), AABB(Vector3(-1.95, 0.0, -1.4), Vector3(3.9, 2.75, 2.9))],
	"amis": [AABB(), AABB(Vector3(-0.95, -0.25, -0.9), Vector3(1.9, 1.3, 1.8))],
	"ilot": [AABB(Vector3(-2.2, -0.9, -1.8), Vector3(4.4, 5.3, 3.6)), AABB(Vector3(-2.2, -0.9, -1.8), Vector3(4.4, 5.3, 3.6))],
}
## What stops the ball on each place, at each stage: this far around a rectangle of the ground, from its marker. Empty: nothing is there.
const SOLIDS := {
	"atelier": [{"foot": Rect2(), "radius_m": 1.1}, {"foot": Rect2(), "radius_m": 2.1}],
	"arbre": [{}, {"foot": Rect2(-1.1, 0.0, 2.3, 0.6), "radius_m": 0.8}],  # as near as the ball touches the picture of the book
	"amis": [{}, {"foot": Rect2(), "radius_m": 0.95}],
}
## The same behind it, to the north, where the ball would be hidden.
const HIDDEN := {
	"atelier": [{}, {"foot": Rect2(0.0, -3.5, 0.0, 3.5), "radius_m": 2.1}],
	"arbre": [{}, {"foot": Rect2(-0.3, -1.8, 1.5, 1.8), "radius_m": 0.8}],
}
## The rocks and the bushes at the edge of the grass, at each stage: x, z, radius.
const ROUNDS: Array[Array] = [
	[Vector3(3.75, -0.5, 0.55), Vector3(-3.4, 0.6, 0.5), Vector3(-3.3, -3.4, 0.5)],
	[Vector3(4.4, -0.6, 0.8), Vector3(4.35, -2.0, 0.65), Vector3(-4.35, 0.6, 0.7), Vector3(-3.9, 1.75, 0.3)],
]
## The mast, the tree and the rock of an islet, from its middle: x, z, and how near the middle of the ball can come.
const ISLET_ROUNDS: Array[Vector3] = [Vector3(-0.5, -0.85, 0.7), Vector3(1.4, -0.55, 1.15), Vector3(-1.6, 0.45, 0.8)]

var stage := 0
## The balls of the friends are on the grass, from the second stage on.
var has_friends := false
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
	$Amis.position = _on(at.amis, GROUND_M)
	$Ilot1.position = _on(at.ilot, ISLET_M)
	for islet in ISLETS:
		roads[islet] = _make_road(at[islet], at.north_m)
	$Chemin.curve = road


func is_there(place: String) -> bool:
	return place != "amis" or has_friends


## False when the ball is where the friends would stand: they wait until it has left.
func has_room_for_friends(ball: Vector2) -> bool:
	var solid: Dictionary = SOLIDS.amis[stage]
	return not solid or ball.distance_to(STAGES[stage].amis) >= solid.radius_m + BALL_RADIUS_M


func get_marker(place: String) -> Marker3D:
	return {"atelier": $Atelier, "arbre": $Arbre, "amis": $Amis, "ilot": $Ilot1}[place]


func get_box(place: String) -> AABB:
	return BOXES[place][stage]


## Where its name is written, just above.
func get_name_point(place: String) -> Vector3:
	var box := get_box(place)
	return get_marker(place).global_transform * (box.get_center() + Vector3.UP * box.size.y / 2.0)


func get_ring() -> Vector3:
	return $Boule.global_position


func get_mast() -> Transform3D:
	return $Ilot1/Mat.global_transform


## The way of a ball that leaves from here: it joins the road without going through anything, then follows it to the mast. From another islet, it comes back over its bridge first.
func make_way(from: Vector2, islet: String) -> Curve3D:
	var way := Curve3D.new()
	var before := _find_road(from)
	if before != islet and not is_on_land(from):
		var back: Curve3D = roads[before]
		var land_m := back.get_closest_offset(_on(Vector2(STAGES[stage][before].x + BRIDGE_SIDE_M, _get_bridge_start()), GROUND_M)) - LEAVE_M
		_join(way, back, from, land_m, -1.0)
		var land := back.sample_baked(land_m)
		from = Vector2(land.x, land.z)
	_join(way, roads[islet], from, roads[islet].get_baked_length(), 1.0)
	var foot: Vector3 = roads[islet].get_point_position(roads[islet].point_count - 1)
	way.add_point(foot)
	return way


## Adds the way from here to this road, then along it as far as end_m. side: 1 to the islet, -1 to the land.
func _join(way: Curve3D, road: Curve3D, from: Vector2, end_m: float, side: float) -> void:
	var join_m := road.get_closest_offset(_on(from, GROUND_M)) + side * JOIN_M
	join_m = minf(join_m, end_m) if side > 0.0 else maxf(join_m, end_m)
	var frame := road.sample_baked_with_rotation(join_m)
	var to := Vector2(frame.origin.x, frame.origin.z)
	var ahead := -Vector2(frame.basis.z.x, frame.basis.z.z).normalized() * side
	var turn := to - ahead * from.distance_to(to) / 2.0
	for i in WAY_STEPS:
		var share := float(i) / WAY_STEPS
		way.add_point(put_on_ground(keep_in(from.lerp(turn, share).lerp(turn.lerp(to, share), share))))
	while (end_m - join_m) * side > 0.0:
		way.add_point(road.sample_baked(join_m))
		join_m += side * 0.25


## The place nearest to this one where the ball can be: on the land, on an islet, or on a road, bridge included. x, z.
func keep_in(place: Vector2) -> Vector2:
	var islet := _find_road(place)
	var middle := _get_nearest_on_road(place, islet)
	var on_road := middle + (place - middle).limit_length(ROAD_HALF_M)
	if on_road.is_equal_approx(place):
		return place
	var kept := on_road
	for other: Vector2 in [_keep_on_land(place), _keep_on_islet(place, islet)]:
		if other.distance_to(place) < kept.distance_to(place):
			kept = other
	return kept


## False on a bridge and on an islet.
func is_on_land(place: Vector2) -> bool:
	return place.y > _get_bridge_start()


## The islet where this place is. Empty before the end of its bridge.
func find_islet(place: Vector2) -> String:
	var islet := _find_road(place)
	return islet if place.y <= STAGES[stage][islet].y + BRIDGE_END_M else ""


## Where a ball that goes this way should head to be in the middle of a bridge: a point of a road, further on. wanted: the way the finger sent it, which no edge turns; on the land, it chooses the road. Once over the bridge, only the way back is helped.
func get_aim(place: Vector2, heading: Vector2, wanted: Vector2) -> Vector2:
	var is_back := heading.y > 0.0 and not is_on_land(place)
	if find_islet(place) and not is_back:
		return place
	if not is_on_land(place):
		return _get_ahead(place, _find_road(place), -AIM_M if is_back else AIM_M)
	var found := _get_ahead(place, ISLETS[0], AIM_M)
	for islet in ISLETS:
		var ahead := _get_ahead(place, islet, AIM_M)
		if absf(wanted.angle_to(ahead - place)) < absf(wanted.angle_to(found - place)):
			found = ahead
	return found


## The point of its road this far after the nearest one.
func _get_ahead(place: Vector2, islet: String, far_m: float) -> Vector2:
	var road: Curve3D = roads[islet]
	var ahead := road.sample_baked(road.get_closest_offset(_on(place, GROUND_M)) + far_m)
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
	for i in KEEP_IN_TRIES:  # out of the book may be out of the land, and back
		var kept := _keep_in_once(place)
		if kept.distance_to(place) < 0.001:
			return kept
		place = kept
	return place


func _keep_in_once(place: Vector2) -> Vector2:
	var at := STAGES[stage]
	for solids: Dictionary in [HIDDEN, SOLIDS]:
		for name: String in solids:
			var solid: Dictionary = solids[name][stage]
			if solid and is_there(name):
				place = _push_out(place, find_nearest(solid, at[name], place), solid.radius_m + BALL_RADIUS_M)
	for solid: Vector3 in ROUNDS[stage]:
		place = _push_out(place, Vector2(solid.x, solid.y), solid.z + BALL_RADIUS_M)
	var share: Vector2 = (place - at.middle) / at.room
	if share.length() <= 1.0:
		return place
	var kept: Vector2 = at.middle + share.normalized() * at.room
	for islet in ISLETS:
		var end := _get_nearest_on_road(Vector2(at[islet].x, _get_bridge_start()), islet)
		var in_mouth := _keep_in_mouth(place, end, Vector2(MOUTH_M, MOUTH_M))
		if in_mouth.distance_to(place) < kept.distance_to(place):
			kept = in_mouth
	return kept


func _keep_on_islet(place: Vector2, islet: String) -> Vector2:
	var middle: Vector2 = STAGES[stage][islet]
	for i in KEEP_IN_TRIES:
		var kept := place
		for solid in ISLET_ROUNDS:
			kept = _push_out(kept, middle + Vector2(solid.x, solid.y), solid.z)
		var share := (kept - middle) / ISLET_ROOM
		if share.length() > 1.0:
			var on_edge := middle + share.normalized() * ISLET_ROOM
			var in_mouth := _keep_in_mouth(kept, middle + Vector2(BRIDGE_SIDE_M, BRIDGE_END_M), ISLET_MOUTH * Vector2(1.0, -1.0))
			kept = in_mouth if in_mouth.distance_to(kept) < on_edge.distance_to(kept) else on_edge
		if kept.distance_to(place) < 0.001:
			return kept
		place = kept
	return place


## Between the bridge that ends here and the ground, as wide as the way on the bridge at one end and wider at the other. size.y: to the south.
func _keep_in_mouth(place: Vector2, end: Vector2, size: Vector2) -> Vector2:
	var wide := ROAD_HALF_M + size.x
	var mouth := PackedVector2Array([end + Vector2(-ROAD_HALF_M, 0.0), end + Vector2(ROAD_HALF_M, 0.0), end + Vector2(wide, size.y), end + Vector2(-wide, size.y)])
	if Geometry2D.is_point_in_polygon(place, mouth):
		return place
	var kept := end
	for i in mouth.size():
		var side := Geometry2D.get_closest_point_to_segment(place, mouth[i], mouth[(i + 1) % mouth.size()])
		if side.distance_to(place) < kept.distance_to(place):
			kept = side
	return kept


## reach: how near the middle of the ball can come.
## In the foot of a solid that stands there.
static func find_nearest(solid: Dictionary, marker: Vector2, place: Vector2) -> Vector2:
	return place.clamp(marker + solid.foot.position, marker + solid.foot.end)


func _push_out(place: Vector2, middle: Vector2, reach: float) -> Vector2:
	if place.distance_to(middle) >= reach:
		return place
	var out := (place - middle).normalized() if place.distance_to(middle) > 0.001 else Vector2.DOWN
	return middle + out * reach


func _make_road(islet: Vector2, north_m: float) -> Curve3D:
	var x := islet.x + BRIDGE_SIDE_M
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
