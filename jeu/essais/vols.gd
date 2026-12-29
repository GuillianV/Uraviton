# Watches a ball on a level and tells its flights: where it leaves the floor, how high and how far, the walls it goes over, the relays it misses, the metres of road it saves.
# Facts, not faults. The same measure for the robot (robot.gd, 120 places per second) and for the lines of a phone (relire.gd, 10 per second).
extends RefCounted

const RADIUS_M := 0.5
const AIR_M := 0.25  # under the ball
const SHORTEST_S := 0.3
const STEP_M := 0.25  # a wall is 0.6 m thick: none is jumped between two looks
const WALL_UP_M := 0.5  # above the floor beside it, so it is a wall and not a border
const DEEPEST_M := 40.0

var _level: Level
var _space: PhysicsDirectSpaceState3D
var _without: Array[RID] = []
var _old := {}
var _flight := {}


func _init(level: Level, space: PhysicsDirectSpaceState3D, ball: RigidBody3D = null) -> void:
	_level = level
	_space = space
	if ball:
		_without = [ball.get_rid()]


## The flight that ends here, if it was long enough, or else nothing.
func look(at_s: float, place: Vector3, flat_mps: float) -> Dictionary:
	var gap_m := _get_gap(place)
	var ended := {}
	if gap_m < AIR_M:
		if _flight:
			ended = _land(at_s, place)
		_flight = {}
	else:
		if not _flight and _old:
			_flight = {"t0": _old.t, "de": _old.place, "v": _old.v, "haut": 0.0, "murs": [], "relais_vus": []}
		if _flight:
			_cross(_old.place, place)
	_old = {"t": at_s, "place": place, "v": flat_mps}
	return ended


## The ball fell or was moved: the flight it was in, without a landing.
func stop(at_s: float, place: Vector3) -> Dictionary:
	var ended := _land(at_s, place) if _flight else {}
	_flight = {}
	_old = {}
	if ended:
		ended.tombe = true
	return ended


func name_place(place: Vector3) -> String:
	var slice := _level._find_nearest(place)
	var road := _get_road(slice)
	var name: String = slice.point.nom if slice.point.nom else "point %d" % slice.point.number
	return name if road == 0 else "%s / %s" % [_level.roads[road].name, name]


func _get_gap(place: Vector3) -> float:
	var hit := _look_down(place)
	return place.y - RADIUS_M - hit.position.y if hit else INF


func _look_down(place: Vector3) -> Dictionary:
	return _space.intersect_ray(PhysicsRayQueryParameters3D.create(place, place + Vector3.DOWN * DEEPEST_M, 1, _without))


func _cross(from: Vector3, to: Vector3) -> void:
	var steps := maxi(1, ceili(from.distance_to(to) / STEP_M))
	for step in range(1, steps + 1):
		var place := from.lerp(to, float(step) / steps)
		var slice := _level._find_nearest(place)
		var relay := _level.find_relay(place)
		if relay and relay.place not in _flight.relais_vus:
			_flight.relais_vus.append(relay.place)
		var hit := _look_down(place)
		if not hit:
			continue
		if hit.position.y > slice.place.y + WALL_UP_M:
			var name := name_place(place)
			if _flight.murs.all(func(wall: Dictionary) -> bool: return wall.mur != name):
				_flight.murs.append({"mur": name, "x": snappedf(place.x, 0.1), "z": snappedf(place.z, 0.1), "marge": snappedf(place.y - RADIUS_M - hit.position.y, 0.01)})
		elif absf((place - slice.place).dot(slice.right)) < slice.half_m:
			_flight.haut = maxf(_flight.haut, place.y - RADIUS_M - hit.position.y)


func _land(at_s: float, place: Vector3) -> Dictionary:
	if at_s - _flight.t0 < SHORTEST_S:
		return {}
	var from: Vector3 = _flight.de
	var flat_m := Vector2(place.x - from.x, place.z - from.z).length()
	var road_m := _measure_road(from, place)
	var missed := []
	for relay in _level.relays:
		var gone := _measure_road(from, relay.place)
		if gone > 0.5 and gone < road_m - 0.5 and relay.place not in _flight.relais_vus:
			missed.append(name_place(relay.place))
	return {"t0": snappedf(_flight.t0, 0.01), "duree_vol": snappedf(at_s - _flight.t0, 0.01), "v": snappedf(_flight.v, 0.1), "haut": snappedf(_flight.haut, 0.01), "metres": snappedf(flat_m, 0.1),
		"chemin_m": snappedf(road_m, 0.1), "de": name_place(from), "dx": snappedf(from.x, 0.1), "dz": snappedf(from.z, 0.1), "a": name_place(place), "ax": snappedf(place.x, 0.1), "az": snappedf(place.z, 0.1),
		"murs": _flight.murs, "relais_manques": missed, "tombe": false}


func _get_road(slice: LevelRoad.Slice) -> int:
	for i in _level.roads.size():
		if slice in _level.roads[i].slices:
			return i
	return 0


## Metres of road from one place to the other, by the road where the ball took off, then the main one. Negative: back.
func _measure_road(from: Vector3, to: Vector3) -> float:
	var one := _level._find_nearest(from)
	var two := _level._find_nearest(to)
	var road_one := _get_road(one)
	var road_two := _get_road(two)
	if road_one == road_two:
		return two.at_m - one.at_m
	if road_one > 0 and road_two == 0:
		var fork: Dictionary = _level.forks[road_one - 1]
		if two.at_m < fork.to_m:
			return two.at_m - fork.from_m - one.at_m if two.at_m <= fork.from_m else 0.0  # beside: the two roads run together
		return _level.roads[road_one].slices[-1].at_m - one.at_m + two.at_m - fork.to_m
	if road_one == 0:
		var fork: Dictionary = _level.forks[road_two - 1]
		return fork.from_m - one.at_m + two.at_m if one.at_m <= fork.from_m else 0.0
	return 0.0
