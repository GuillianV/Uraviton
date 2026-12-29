# Does a fast ball pass through a wall? Thrown at every wall of a level, face on and slanted. The probe of the developer (espace/developpeur/sondes/murs.gd) plus a finger that keeps pushing toward the wall.
# godot --headless --path jeu --fixed-fps 60 res://essais/murs.tscn -- pas=3 phases=4 vitesse=35 doigt=26 [niveau=res://...]     # one program for each speed, 25, 30 and 35, with doigt=0 and doigt=26
extends Node3D
var SPEEDS: Array[float] = [25.0, 30.0, 35.0]
const ANGLES: Array[float] = [90.0, 60.0, 45.0, 30.0, 15.0]  # from the wall
const RADIUS_M := 0.5
const BEFORE_M := 1.5
var game: Node3D
var b: RigidBody3D
var c: Camera3D
var through := 0
var finger_px := 0.0  # per physics step, toward the wall, whatever the camera does
var pushed_mps := 0.0
var gaps := {}  # no wall where another road begins

func _ready() -> void:
	var step := 3.0
	var phases := 3
	var path := "res://niveaux/tutoriel.json"
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		match p[0]:
			"pas": step = float(p[1])
			"phases": phases = int(p[1])
			"niveau": path = p[1]
			"vitesse": SPEEDS = [float(p[1])]
			"doigt": finger_px = float(p[1])
	game = load("res://principal.tscn").instantiate()
	game.level_path = path
	add_child(game)
	game.set_physics_process(false)
	b = game.get_node("Bille")
	c = game.get_node("Camera")
	var level: Level = game.level
	for speed in SPEEDS:
		for angle in ANGLES:
			var n := 0; var crossed := 0; var over := 0; var deepest := -INF; var floor_lost := 0
			for road in level.roads:
				var next_m := 0.0
				for i in range(1, road.slices.size() - 1):
					var s := road.slices[i]
					if s.at_m < next_m or not s.has_floor: continue
					next_m = s.at_m + step
					for side: float in [-1.0, 1.0]:
						if not _has_wall(road, i, side): continue
						for sense: float in ([1.0] if angle == 90.0 else [1.0, -1.0]):
							for k in phases:
								var r := await _throw(road, i, side, sense, speed, angle, k / float(phases))
								if r.is_empty(): continue
								n += 1
								deepest = maxf(deepest, r.deep)
								if r.kind == "through":
									crossed += 1
									if crossed <= 4: print("  TRAVERSE %s %.1f m, cote %d sens %d, %s" % [road.name, s.at_m, side, sense, r])
								elif r.kind == "over": over += 1
								elif r.kind == "floor": floor_lost += 1
			through += crossed
			print("MURS %d m/s %d deg : %d tirs, %d traversent, %d par-dessus, %d sous le sol, centre au plus pres de la face %.2f m" % [speed, angle, n, crossed, over, floor_lost, -deepest])
	for body: String in ["Blocs", "Mat"]:
		for shape: CollisionShape3D in level.get_node(body).get_children():
			await _throw_at_shape(shape, body)
	print("TOTAL traversees : ", through, " ; vers le mur au plus ", pushed_mps, " m/s ; poussee ", b.settings.push_mps_per_pixel)
	get_tree().quit(0)

func _throw(road: LevelRoad, i: int, side: float, sense: float, speed: float, angle: float, phase: float) -> Dictionary:
	var s := road.slices[i]
	var out := s.right * side
	var a := deg_to_rad(angle)
	var way := (out * sin(a) + s.way * sense * cos(a)).normalized()
	var start := s.place + out * (s.half_m - RADIUS_M - 0.02) + Vector3.UP * (RADIUS_M + 0.005) - way * (BEFORE_M + phase * speed / 120.0)
	var local := _nearest(road, i, start)
	if _out(road.slices[local], start, side) > -RADIUS_M or _out(road.slices[local], start, -side) > -RADIUS_M: return {}  # outside
	start.y = road.slices[local].place.y + RADIUS_M + 0.01
	b.go_to(start)
	c.place_behind(atan2(-way.x, -way.z))
	b.linear_velocity = way * speed
	b._deaf_s = 0.0
	var deep := -INF
	for t in 40:
		_push(out)
		await get_tree().physics_frame
		var p := b.global_position
		local = _nearest(road, local, p)
		var near := road.slices[local]
		if local < 2 or local > road.slices.size() - 3 or not (_has_wall(road, local - 1, side) and _has_wall(road, local, side) and _has_wall(road, local + 1, side)): break
		var up := p.y - near.place.y
		var o := _out(near, p, side)
		if up > Level.WALL_HEIGHT_M:
			if o > 0.0: return {"kind": "over", "deep": deep}
			continue
		if o > 0.0: return {"kind": "through", "deep": maxf(deep, o), "tick": t, "place": p, "up": up}
		if up < 0.0: return {"kind": "floor", "deep": deep}
		deep = maxf(deep, o)
	return {"kind": "held", "deep": deep}

func _push(way: Vector3) -> void:
	if finger_px <= 0.0: return
	var local := way.rotated(Vector3.UP, -c.get_push_heading())
	b.push(Vector2(local.x, local.z).normalized() * finger_px)
	var side := b.linear_velocity.dot(way)
	pushed_mps = maxf(pushed_mps, side)

func _has_wall(road: LevelRoad, i: int, side: float) -> bool:
	var key := [road.name, i, side]
	if key not in gaps:
		var s := road.slices[i]
		gaps[key] = s.has_floor and s.point["gauche" if side < 0.0 else "droite"] == "mur" and not game.level._is_on_other_floor(road, i, side, true)
	return gaps[key]

func _out(s: LevelRoad.Slice, p: Vector3, side: float) -> float:
	return (p - s.place).dot(s.right) * side - s.half_m

func _nearest(road: LevelRoad, i: int, p: Vector3) -> int:
	var best := i
	for j in range(maxi(i - 25, 0), mini(i + 26, road.slices.size())):
		if road.slices[j].place.distance_squared_to(p) < road.slices[best].place.distance_squared_to(p): best = j
	return best

## Around each block and the mast: the ball must not come out behind it.
func _throw_at_shape(shape: CollisionShape3D, what: String) -> void:
	var is_box := shape.shape is BoxShape3D
	var half: Vector3 = shape.shape.size / 2.0 if is_box else Vector3(0.25, 4.0, 0.25)
	for speed in SPEEDS:
		var n := 0; var crossed := 0; var over := 0
		for axis: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
			for angle: float in [90.0, 60.0, 45.0, 30.0]:
				for k in 12:
					var slide := (k / 11.0 - 0.5) * 1.6 * half.x if is_box else 0.0
					var a := deg_to_rad(angle)
					var way := shape.global_basis * (-axis * sin(a) + Vector3.RIGHT * cos(a))
					var aim_at := shape.global_transform * (axis * (half.z + RADIUS_M) + Vector3.RIGHT * slide)
					var start := aim_at - way * (1.0 + k / 12.0 * speed / 120.0)
					var top := shape.global_position.y + half.y
					start.y = (game.level.finish.place.y if not is_box else top - (0.8 if half.y < 1.0 else 1.6)) + (RADIUS_M if is_box else 0.0) + 0.01
					b.go_to(start)
					b.linear_velocity = way * speed
					n += 1
					b._deaf_s = 0.0
					for t in 30:
						_push(way)
						await get_tree().physics_frame
						var p := shape.global_transform.affine_inverse() * b.global_position
						if absf(p.x) > half.x: break
						if p.dot(axis) < half.z:
							if b.global_position.y > top: over += 1
							else:
								crossed += 1
							break
		through += crossed
		print("%s %s %d m/s : %d tirs, %d traversent, %d par-dessus" % [what, shape.name, speed, n, crossed, over])
