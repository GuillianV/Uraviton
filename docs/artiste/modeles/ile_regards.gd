# What the camera looks at along the paths, to know whether a thing hides it. Used by ile_decor.gd (which moves the thing) and by the measure.
# The ball is on the floor, 3 m up, and 6 m above the walls; in the middle and at both sides; the camera is behind it or late in a turn.
extends RefCounted

const STEP_M := 2.0
const UP_M: Array[float] = [0.0, 3.0, Level.WALL_HEIGHT_M + 6.0]
const LATE_DEG: Array[float] = [-50.0, -25.0, 0.0, 25.0, 50.0]
const AHEAD_M: Array[float] = [5.0, 10.0, 20.0, 30.0]  # 30 m: one second at 30 m/s
const HALF_VIEW_DEG := 17.0  # half of what the phone shows from left to right
const FAR_M := 48.0
## The long flight of the user over the yellow hole, ball and camera (up to 12 m), on three real games: nothing stands there.
const FLIGHT := AABB(Vector3(-2.0, -30.0, -212.0), Vector3(18.0, 44.0, 86.0))

var _level: Level
var _floor := TriangleMesh.new()  # of the paths: what a crest hides is not hidden by the land
var _groups: Array[Dictionary] = []  # {place, stops: Array of {text, eye, looks: Array of [Vector3, String]}}, one for each place along the path


func _init(level: Level) -> void:
	_level = level
	_read_floor()
	var settings: DrivingSettings = load("res://bille/conduite.tres")
	for r in level.roads.size():
		var road := level.roads[r]
		var end_m := road.slices[-1].at_m
		var at_m := 0.0
		var floor_half_m := 0.0  # over a hole, a ball that low left by the lip: as wide as the lip, not as the landing
		while at_m < end_m:
			var slice := road.slices[road.find_slice(at_m)]
			var stops: Array[Dictionary] = []
			if slice.has_floor:
				floor_half_m = slice.half_m
			for up_m in UP_M:
				for part: float in [-1.0, 0.0, 1.0]:
					var ball := road.get_place(at_m) + slice.right * part * (floor_half_m - 1.0 if up_m == 0.0 else slice.half_m) + Vector3.UP * (Level.BALL_RADIUS_M + up_m)
					for late in LATE_DEG:
						var way := slice.way.rotated(Vector3.UP, deg_to_rad(late))
						var eye := ball - way * settings.camera_distance_m + Vector3.UP * settings.camera_height_m
						var looks: Array = [[ball, "la bille"]]
						for ahead_m in AHEAD_M:
							var next := road.get_place(minf(at_m + ahead_m, end_m)) + Vector3.UP * 0.3
							var gap := next - ball
							if rad_to_deg(way.angle_to(Vector3(gap.x, 0.0, gap.z))) < HALF_VIEW_DEG and not _floor.intersect_segment(eye, next):
								looks.append([next, "%d m devant" % ahead_m])
						stops.append({"text": "%s %d m, bille à %d m de haut, caméra %d°" % [road.name, at_m, up_m, late], "eye": eye, "looks": looks})
			_groups.append({"place": slice.place, "stops": stops})
			at_m += STEP_M


func _read_floor() -> void:
	var faces := PackedVector3Array()
	for road in _level.roads:
		for i in range(1, road.slices.size()):
			var one := road.slices[i - 1]
			var next := road.slices[i]
			var is_slit := i > 1 and next.has_floor and road.slices[i - 2].has_floor  # the 0.5 m behind the first lip
			if one.has_floor or is_slit:
				var corners: Array[Vector3] = [one.place - one.right * one.half_m, one.place + one.right * one.half_m, next.place + next.right * next.half_m, next.place - next.right * next.half_m]
				faces.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	_floor.create_from_faces(faces)


## The looks that a thing stops. most: enough of them.
func find_hidden(mesh: Mesh, solid: TriangleMesh, at: Transform3D, most := 1000000) -> PackedStringArray:
	var hidden := PackedStringArray()
	var box := (at * mesh.get_aabb()).grow(0.1)
	var middle := box.get_center()
	var far_m := FAR_M + Vector2(box.size.x, box.size.z).length() / 2.0
	var is_land := box.size.x > 20.0  # an eye in the box of a piece of land is not in the land
	var inside := at.affine_inverse()
	for group in _groups:
		if group.place.distance_to(middle) > far_m + 12.0:
			continue
		for stop: Dictionary in group.stops:
			var eye: Vector3 = stop.eye
			if eye.distance_squared_to(middle) > far_m * far_m:
				continue
			if not is_land and box.has_point(eye):
				hidden.append(stop.text + ", caméra dedans")
			else:
				for look: Array in stop.looks:
					if box.intersects_segment(eye, look[0]) and solid.intersect_segment(inside * eye, inside * look[0]):
						hidden.append("%s, cache %s" % [stop.text, look[1]])
			if hidden.size() >= most:
				return hidden
	return hidden


static func is_in_flight(mesh: Mesh, at: Transform3D) -> bool:
	if not FLIGHT.intersects(at * mesh.get_aabb()):
		return false
	for spot in mesh.get_faces():
		if FLIGHT.has_point(at * spot):
			return true
	return false


func count() -> int:
	var total := 0
	for group in _groups:
		for stop: Dictionary in group.stops:
			total += stop.looks.size()
	return total


## Metres from the nearest of these points to the outside of a path. Under 0: on it. within: how far the points are from the middle.
func find_gap(points: PackedVector3Array, middle: Vector3, within: float) -> float:
	var smallest := INF
	for road in _level.roads:
		for slice in road.slices:
			if not slice.has_floor or Vector2(slice.place.x - middle.x, slice.place.z - middle.z).length() > within + slice.half_m + 2.0:
				continue
			for spot in points:
				var away := spot - slice.place
				if absf(away.dot(slice.way)) < 0.6:
					smallest = minf(smallest, absf(away.dot(slice.right)) - slice.half_m - 0.6)
	return smallest
