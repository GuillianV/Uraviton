# Does a ball that rolls along a wall catch on a joint, or pass through it? The same throws for two versions: written once from the walls of one, thrown in both. Started by jeu/essais/v13.py.
# godot --headless --path jeu --fixed-fps 60 res://essais/raccords.tscn -- ecrire=/tmp/tirs.json                         # the throws at the joints of this version
# godot --headless --path jeu --fixed-fps 60 res://essais/raccords.tscn -- tirs=/tmp/tirs.json sortie=/tmp/a.json part=1/6 [panne=cale|fantome]
#   panne: a wedge that sticks 15 cm out of the walls, or a ball that touches nothing. The check must ring.
extends "res://essais/murs.gd"

const GRAZES: Array[float] = [4.0, 10.0, 20.0]  # degrees from the wall: a ball that follows it
const AFTER_START_M: Array[float] = [0.1, 0.4, 0.8]  # where it touches, past the beginning of a wall
const AROUND_M: Array[float] = [-0.6, 0.0, 0.6]  # the same around any other joint
const FINGERS: Array[float] = [0.0, 26.0]
const RIDE_TICKS := 45  # 11 m at 30 m/s
const PLAIN_EVERY_M := 4.0
const BEND_DEG := 1.0  # between two slices
const BEND_EVERY_M := 1.5
const CATCH_PART := 0.6  # what is left, one step later, of the speed it had: a wall at 20 degrees leaves 0.77
const STILL_MPS := 1.0
const NEAR_M := 25.0
const STEP_M := 0.3  # the floor in front is that much higher: thrown backwards at a drop
const CLEAR_M := 0.2  # floor left in front of the ball: nothing should be there to stop it


func _ready() -> void:
	var values := {"ecrire": "", "tirs": "", "sortie": "", "part": "1/1", "panne": "", "niveau": "res://niveaux/tutoriel.json"}
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		values[parts[0]] = parts[1]
	game = load("res://principal.tscn").instantiate()
	game.level_path = values.niveau
	add_child(game)
	game.set_physics_process(false)
	b = game.get_node("Bille")
	c = game.get_node("Camera")
	if values.ecrire:
		var throws := _list_throws()
		FileAccess.open(values.ecrire, FileAccess.WRITE).store_string(JSON.stringify(throws))
		print("FINI %d tirs" % throws.size())
		get_tree().quit(0)
		return
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string(values.tirs))
	var part := int(values.part.split("/")[0]) - 1
	var parts := int(values.part.split("/")[1])
	if values.panne == "fantome":
		b.collision_mask = 0
	var results := []
	for i in range(part, all.size(), parts):
		var wedge: Node3D = _add_wedge(all[i]) if values.panne == "cale" else null
		results.append([i] + await _ride(all[i]))
		if wedge:
			wedge.free()
	FileAccess.open(values.sortie, FileAccess.WRITE).store_string(JSON.stringify(results))
	print("FINI %d tirs" % results.size())
	get_tree().quit(0)


func _list_throws() -> Array:
	var throws := []
	for road: LevelRoad in game.level.roads:
		for side: float in [-1.0, 1.0]:
			var last_plain_m := -INF
			var last_bend_m := -INF
			for i in range(1, road.slices.size() - 1):
				if not _has_wall(road, i, side):
					continue
				var s := road.slices[i]
				var begins := not _has_wall(road, i - 1, side)
				var ends := not _has_wall(road, i + 1, side)
				var kind := ""
				if begins or ends:
					kind = "bout"
				elif s.is_welded != road.slices[i - 1].is_welded:
					kind = "soudure"
				elif rad_to_deg(s.way.angle_to(road.slices[i - 1].way)) > BEND_DEG and s.at_m - last_bend_m > BEND_EVERY_M:
					kind = "virage"
					last_bend_m = s.at_m
				elif s.at_m - last_plain_m > PLAIN_EVERY_M:
					kind = "mur"
					last_plain_m = s.at_m
				if not kind:
					continue
				for sense: float in [1.0, -1.0]:
					var starts := begins if sense > 0.0 else ends
					for past_m in AFTER_START_M if starts else AROUND_M:
						for graze in GRAZES:
							_add_throws(throws, road, i, side, sense, past_m, graze, kind)
	return throws


func _add_throws(throws: Array, road: LevelRoad, i: int, side: float, sense: float, past_m: float, graze: float, kind: String) -> void:
	var s := road.slices[i]
	var out := s.right * side
	var along := s.way * sense
	var a := deg_to_rad(graze)
	var way := (out * sin(a) + along * cos(a)).normalized()
	var touch := s.place + out * (s.half_m - RADIUS_M - 0.01) + along * past_m
	var start := touch - way * 1.5
	var near := _list_near(s.place)
	if _get_outside(start, near) > -RADIUS_M or _get_outside(start - way * RADIUS_M, near) > 0.0:
		return  # it would begin in a wall
	start.y = _get_closest(start, near).place.y + RADIUS_M + 0.01
	for speed in SPEEDS:
		for finger in FINGERS:
			throws.append({"ou": "%s %.1f m, %s, %s" % [road.name, s.at_m, "gauche" if side < 0.0 else "droite", "aller" if sense > 0.0 else "retour"], "genre": kind, "de": [start.x, start.y, start.z], "vers": [way.x, way.y, way.z],
				"vitesse": speed, "doigt": finger, "degres": graze, "mur": [touch.x + out.x * RADIUS_M, touch.y, touch.z + out.z * RADIUS_M]})


## What became of it, the least part of its speed that a step left, where that was, its speed at the end, its last place.
func _ride(throw: Dictionary) -> Array:
	var start := Vector3(throw.de[0], throw.de[1], throw.de[2])
	var way := Vector3(throw.vers[0], throw.vers[1], throw.vers[2])
	var near := _list_near(start)
	finger_px = throw.doigt
	b.go_to(start)
	c.place_behind(atan2(-way.x, -way.z))
	b.linear_velocity = way * throw.vitesse
	b._deaf_s = 0.0
	var kind := "tenu"
	var least := 1.0
	var least_at := start
	var stopped_by := ""
	var last := start
	var before := Vector2(way.x, way.z) * float(throw.vitesse)
	for tick in RIDE_TICKS:
		_push(way)
		await get_tree().physics_frame
		var p := b.global_position
		var now := Vector2(b.linear_velocity.x, b.linear_velocity.z)
		if tick > 0 and before.length() > 5.0:
			var left := now.dot(before) / before.length_squared()
			if left < least:
				least = left
				least_at = p
				if left < CATCH_PART:
					stopped_by = _name_what_stopped(last, Vector3(before.x, 0.0, before.y).normalized(), near)
		before = now
		last = p
		var closest := _get_closest(p, near)
		var up := p.y - closest.place.y
		var outside := _get_outside(p, near)
		if up > Level.WALL_HEIGHT_M and outside > 0.0:
			kind = "par-dessus"
			break
		if outside > INSIDE_WALL_M:
			var is_open: bool = not closest.has_floor or closest.point["gauche" if (p - closest.place).dot(closest.right) < 0.0 else "droite"] != "mur"
			kind = "sorti" if is_open else "traverse"
			break
		if closest.has_floor and up < 0.0:
			kind = "sous le sol"
			break
	if kind == "tenu" and before.length() < STILL_MPS:
		kind = "arrete"
	elif kind == "tenu" and stopped_by:
		kind = stopped_by
	var end := b.global_position
	return [kind, snappedf(least, 0.001), [snappedf(least_at.x, 0.01), snappedf(least_at.y, 0.01), snappedf(least_at.z, 0.01)], snappedf(before.length(), 0.01), [snappedf(end.x, 0.001), snappedf(end.y, 0.001), snappedf(end.z, 0.001)]]


## A corner of the road, a step or a block may stop it. On open floor along a wall, only a bad joint does.
func _name_what_stopped(p: Vector3, ahead: Vector3, near: Array[LevelRoad.Slice]) -> String:
	var ray := PhysicsRayQueryParameters3D.create(p, p + ahead * (RADIUS_M + 0.5))
	ray.exclude = [b.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.collider.name in ["Blocs", "Mat"]:
		return "bloc"
	var next := p + ahead * (RADIUS_M + 0.1)
	if _get_closest(next, near).place.y > p.y - RADIUS_M + STEP_M:
		return "coin"
	return "coin" if _get_outside(next, near) > -CLEAR_M else "accroche"


func _list_near(place: Vector3) -> Array[LevelRoad.Slice]:
	var near: Array[LevelRoad.Slice] = []
	for road: LevelRoad in game.level.roads:
		for slice in road.slices:
			if slice.place.distance_squared_to(place) < NEAR_M * NEAR_M:
				near.append(slice)
	return near


func _get_closest(p: Vector3, near: Array[LevelRoad.Slice]) -> LevelRoad.Slice:
	var closest := near[0]
	for slice in near:
		if slice.place.distance_squared_to(p) < closest.place.distance_squared_to(p):
			closest = slice
	return closest


func _add_wedge(throw: Dictionary) -> Node3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(0.3, 1.0, 0.3)
	body.add_child(shape)
	add_child(body)
	body.global_position = Vector3(throw.mur[0], throw.mur[1], throw.mur[2])
	return body
