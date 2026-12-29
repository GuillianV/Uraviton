# The places of the home island, at each stage. The island of the artist holds this scene: what is touched, the camera and the way of the ball all come from here.
# The sea is at 0. -z is the north, in front of the camera. How to use it: docs/developpeur/accueil.md.
@tool
class_name HomePlaces
extends Node3D

## The island of the artist takes the place of the plain shapes as soon as it exists.
const ISLAND := "res://art/accueil/ile_accueil.tscn"
const PLAIN_ISLAND := "res://accueil/ile_simple.tscn"

const GROUND_M := 1.35  # flat wherever the ball can go
const ISLET_M := 1.25
const BRIDGE_ARC_M := 0.2
const BALL_RADIUS_M := 0.78
const BALL_RADIUS_ON_ISLET_M := 0.55
const ROAD_WIDTH_M := 1.75
const BRIDGE_WIDTH_M := 1.15
const MAST_SIZE := 0.5  # of art/arrivee.tscn
const ROAD_STEPS := 12  # places between two points of the road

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

var stage := 0
## From the ring of the ball to the foot of the mast, on the ground.
var road: Curve3D


func _ready() -> void:
	set_stage(stage)


static func open_island() -> Node3D:
	return load(ISLAND if ResourceLoader.exists(ISLAND) else PLAIN_ISLAND).instantiate()


static func find_in(island: Node3D) -> HomePlaces:
	return island.find_children("*", "HomePlaces", true, false)[0]


func set_stage(value: int) -> void:
	stage = value
	var at := STAGES[stage]
	$Atelier.position = _on(at.atelier, GROUND_M)
	$Atelier.rotation_degrees.y = at.atelier_deg
	$Arbre.position = _on(at.arbre, GROUND_M)
	$Ilot1.position = _on(at.ilot, ISLET_M)
	_draw_road(at.ilot, at.north_m)


func get_marker(place: String) -> Marker3D:
	return {"atelier": $Atelier, "arbre": $Arbre, "ilot": $Ilot1}[place]


func get_box(place: String) -> AABB:
	return BOXES[place][stage]


## The place nearest to this one where the ball can be, on the land. x, z.
func keep_in(place: Vector2) -> Vector2:
	var at := STAGES[stage]
	for name: String in SOLIDS:
		var solid: Dictionary = SOLIDS[name][stage]
		var foot: Vector2 = at[name]
		var nearest := Geometry2D.get_closest_point_to_segment(place, foot, foot + Vector2(0.0, -solid.behind_m))
		var reach: float = solid.radius_m + BALL_RADIUS_M
		if place.distance_to(nearest) < reach:
			var out := (place - nearest).normalized() if place.distance_to(nearest) > 0.001 else Vector2.DOWN
			place = nearest + out * reach
	var share: Vector2 = (place - at.middle) / at.room
	return at.middle + share.limit_length(1.0) * at.room


func _draw_road(islet: Vector2, north_m: float) -> void:
	var x := islet.x + 0.7
	var bridge_end := islet.y + 1.75
	var bridge_start := north_m + 0.25
	var flat := [
		Vector2(0.0, 0.8), Vector2(0.1, -1.4), Vector2(-0.2, north_m * 0.45), Vector2(x * 0.7, north_m * 0.75), Vector2(x, bridge_start),
		Vector2(x, bridge_end), Vector2(x, islet.y + 0.9), Vector2(islet.x + 0.25, islet.y + 0.35),
	]
	road = Curve3D.new()
	for i in flat.size() - 1:
		var before: Vector2 = flat[maxi(i - 1, 0)]
		var after: Vector2 = flat[mini(i + 2, flat.size() - 1)]
		for step in ROAD_STEPS:
			var place: Vector2 = flat[i].cubic_interpolate(flat[i + 1], before, after, float(step) / ROAD_STEPS)
			road.add_point(_on(place, _get_height(place.y, bridge_start, bridge_end)))
	road.add_point(_on(flat[-1], ISLET_M))
	$Chemin.curve = road


func _get_height(z: float, bridge_start: float, bridge_end: float) -> float:
	var share := clampf(inverse_lerp(bridge_start, bridge_end, z), 0.0, 1.0)
	return lerpf(GROUND_M, ISLET_M, share) + BRIDGE_ARC_M * sin(PI * share)


func _on(place: Vector2, height_m: float) -> Vector3:
	return Vector3(place.x, height_m, place.y)
