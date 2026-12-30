# How hard a ball that "catches" really hits: angle to the true face, gap and turn to the edge of the floor. Put it with a scene like raccords.tscn in essais/ of a COPY of jeu/, then the same arguments as raccords.gd (tirs= sortie= part=).
extends "res://essais/raccords.gd"
var found := []
func _name_what_stopped(p: Vector3, ahead: Vector3, near: Array[LevelRoad.Slice]) -> String:
	var kind := super(p, ahead, near)
	if kind == "accroche":
		var state := PhysicsServer3D.body_get_direct_state(b.get_rid())
		var best := []
		for k in state.get_contact_count():
			var n := state.get_contact_local_normal(k)
			if absf(n.y) > 0.7: continue
			var flat := Vector2(n.x, n.z).normalized()
			var graze := rad_to_deg(asin(clampf(-Vector2(ahead.x, ahead.z).dot(flat), -1, 1)))
			var at := state.get_contact_local_position(k)
			if best.is_empty() or graze > best[0]:
				best = [snappedf(graze, 0.1), snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), snappedf(_get_edge_gap(Vector2(at.x, at.z), near), 0.001), snappedf(_get_turn(Vector2(at.x, at.z), flat), 0.1), state.get_contact_collider_object(k).name, snappedf(n.y, 0.01)]
		found.append(best)
	return kind
func _get_edge_gap(at: Vector2, _near: Array[LevelRoad.Slice]) -> float:
	var least := INF
	for road: LevelRoad in game.level.roads:
		for i in range(1, road.slices.size()):
			if road.slices[i].place.distance_to(Vector3(at.x, road.slices[i].place.y, at.y)) > 12.0: continue
			for side: float in [-1.0, 1.0]:
				var a := road.slices[i - 1].get_corner(side)
				var z := road.slices[i].get_corner(side)
				least = minf(least, at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(a.x, a.z), Vector2(z.x, z.z))))
	return least
func _ride(throw: Dictionary) -> Array:
	found.clear()
	var row: Array = await super(throw)
	return row + [found.duplicate(true)]

func _get_turn(at: Vector2, flat: Vector2) -> float:
	var least := INF
	for road: LevelRoad in game.level.roads:
		for i in range(1, road.slices.size()):
			if road.slices[i].place.distance_to(Vector3(at.x, road.slices[i].place.y, at.y)) > 12.0: continue
			for side: float in [-1.0, 1.0]:
				var a := road.slices[i - 1].get_corner(side)
				var z := road.slices[i].get_corner(side)
				var p := Vector2(a.x, a.z)
				var q := Vector2(z.x, z.z)
				if p.distance_to(q) < 0.005 or at.distance_to(Geometry2D.get_closest_point_to_segment(at, p, q)) > 0.3: continue
				least = minf(least, rad_to_deg(asin(clampf(absf((q - p).normalized().dot(flat)), 0, 1))))
	return least
