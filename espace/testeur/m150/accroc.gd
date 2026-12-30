# For each step that costs a ball more than CATCH_PART: the angle it really hit at, and the angle of the wall as the eye sees it, over 1.2 m.
extends "res://essais/raccords.gd"

const REACH_M := 0.6
var _hits := []


func _name_what_stopped(p: Vector3, ahead: Vector3, near: Array[LevelRoad.Slice]) -> String:
	var kind := super(p, ahead, near)
	if kind == "accroche":
		var state := PhysicsServer3D.body_get_direct_state(b.get_rid())
		var hit := []
		for k in state.get_contact_count():
			var normal := state.get_contact_local_normal(k)
			if absf(normal.y) > 0.7:
				continue
			var graze := _get_graze(ahead, Vector2(normal.x, normal.z))
			if hit.is_empty() or graze > hit[0]:
				var at := state.get_contact_local_position(k)
				hit = [graze, at.x, at.y, at.z] + _get_wall_graze(at, ahead)
		_hits.append(hit)
	return kind


func _get_graze(ahead: Vector3, normal: Vector2) -> float:
	return rad_to_deg(asin(clampf(-Vector2(ahead.x, ahead.z).normalized().dot(normal.normalized()), -1.0, 1.0)))


## Angle with the chord of the floor edge around the point, and how far the point is from that edge.
func _get_wall_graze(at: Vector3, ahead: Vector3) -> Array:
	var here := Vector2(at.x, at.z)
	var least := INF
	var best: LevelRoad
	var best_i := 0
	var best_side := 1.0
	for road: LevelRoad in game.level.roads:
		for i in range(1, road.slices.size()):
			if road.slices[i].place.distance_squared_to(at) > 225.0:
				continue
			for side: float in [-1.0, 1.0]:
				var gap := here.distance_to(Geometry2D.get_closest_point_to_segment(here, _flat(road, i - 1, side), _flat(road, i, side)))
				if gap < least:
					least = gap
					best = road
					best_i = i
					best_side = side
	if not best:
		return [-1.0, -1.0]
	var i := best_i - 1
	while i > 0 and _flat(best, i, best_side).distance_to(here) < REACH_M:
		i -= 1
	var j := best_i
	while j < best.slices.size() - 1 and _flat(best, j, best_side).distance_to(here) < REACH_M:
		j += 1
	var from := _toward(here, _flat(best, i, best_side))
	var to := _toward(here, _flat(best, j, best_side))
	var chord := (to - from).normalized()
	return [rad_to_deg(asin(clampf(absf(chord.cross(Vector2(ahead.x, ahead.z).normalized())), 0.0, 1.0))), least]


func _toward(here: Vector2, far: Vector2) -> Vector2:
	return here + (far - here).limit_length(REACH_M)


func _flat(road: LevelRoad, i: int, side: float) -> Vector2:
	var corner := road.slices[i].get_corner(side)
	return Vector2(corner.x, corner.z)


func _ride(throw: Dictionary) -> Array:
	_hits.clear()
	var row: Array = await super(throw)
	return row + [_hits.duplicate(true)]
