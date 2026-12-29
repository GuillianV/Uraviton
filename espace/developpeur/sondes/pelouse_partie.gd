# The lawn rule in the real level: his recorded games, the great flight thrown again, rolling along every edge, and how deep the ball is seen in the lawn.
# Same copy as pelouse.gd, with pelouse_partie.tscn, and his places written by pelouse_poses.py.
# godot --headless --path COPY --fixed-fps 60 res://tests/pelouse_partie.tscn -- poses=/chemin/poses.json [pas=6] [part=0/4]
# With --fixed-fps 60 each picture falls on a step: 97 for the depth on the picture.
extends Node3D
var game: Node3D
var b: RigidBody3D
var c: Camera3D
var level: Level
var part := 0
var parts := 1

func _ready() -> void:
	var step := 6.0; var poses := ""
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p[0] == "part": part = int(p[1].split("/")[0]); parts = int(p[1].split("/")[1])
		if p[0] == "pas": step = float(p[1])
		if p[0] == "poses": poses = p[1]
	game = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	b = game.get_node("Bille"); c = game.get_node("Camera"); level = game.level
	print("PELOUSE triangles : ", level._lawn.get_faces().size() / 3 if level._lawn else 0)
	if part == 0:
		if poses: _replay(poses)
		await _great_flight()
		_stand_everywhere()
		if level._lawn:
			await _see_depth()
			game.set_physics_process(false)
			print("TEMOIN, la regle coupee :")
			await _see_depth()
	print("DEBUT du sol : ", level.roads[0].slices[0].place)
	game.set_physics_process(false)
	await _roll(step)
	get_tree().quit(0)

func _replay(path: String) -> void:
	var games: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for title: String in games:
		var lost := 0; var lawn := 0; var where := []
		for r: Array in games[title]:
			var p := Vector3(r[1], r[2], r[3])
			lost += int(level.is_fallen(p))
			if level.is_in_lawn(p):
				lawn += 1
				where.append([r[0], p])
		print("PARTIE %s : %d places, %d perdues, %d dans la pelouse %s" % [title, games[title].size(), lost, lawn, where.slice(0, 6)])

## Thrown from where he was 9 m before the top of the yellow ramp, with his direction.
func _great_flight() -> void:
	var from := Vector3(1.588, 0.52, -135.336)
	var way := Vector3(0.723, 0.0, -2.839).normalized()
	for speed: float in [25.0, 28.8, 30.0, 35.0]:
		for thumb_px: float in [0.0, 4.0, 7.5]:  # each step; 7.5: his slides, 290 pixels every 0.32 s
			b.go_to(from)
			c.place_behind(atan2(-way.x, -way.z))
			b.linear_velocity = way * speed
			var top := -INF; var land := Vector3.INF; var in_air := false; var fell := false; var low := INF
			for t in 360:
				var before := b.global_position
				b.push(Vector2(0.0, -thumb_px))
				await get_tree().physics_frame
				var p := b.global_position
				if p.distance_to(before) > 2.0:
					fell = true
					break
				if not b.get_floor_material() and p.y > 3.0: in_air = true
				if in_air:
					top = maxf(top, p.y)
					if level._lawn:
						var hit := level._lawn.intersect_segment(p, p + Vector3.DOWN * 100.0)
						if hit: low = minf(low, p.y - 0.5 - hit.position.y)
					if b.get_floor_material():
						land = p
						break
			print("GRAND VOL %.1f m/s, doigt %.1f px par pas : %s, plus haut %.1f m, pose %s, au plus pres de la pelouse %.2f m" % [speed, thumb_px, "CHUTE" if fell else "pas de chute", top, land, low])

## Every place where a ball can be on the floor, up to its edge, on the floor and up to 6 m over it.
func _stand_everywhere() -> void:
	var n := 0; var wrong := 0
	for road in level.roads:
		for s in road.slices:
			if not s.has_floor: continue
			for k in 21:
				for up: float in [0.5, 0.49, 1.0, 2.0, 4.0, 6.0]:
					n += 1
					var p := s.get_corner(k / 10.0 - 1.0) + Vector3.UP * up
					if level.is_fallen(p):
						wrong += 1
						if wrong < 5: print("  TORT pose ", road.name, " ", s.at_m, " ", p)
	print("PLACES sur le sol et au-dessus : %d, %d comptees perdues" % [n, wrong])

var touches := 0
var is_touching := false
func _count_touch() -> void:
	var is_in := level.is_in_lawn(b.global_position)
	touches += int(is_in and not is_touching)
	is_touching = is_in

## With the game running: thrown over the walls, how deep is the lowest point of the ball under the lawn, on the picture?
func _see_depth() -> void:
	get_tree().physics_frame.connect(_count_touch)  # just before the game looks at the ball
	for speed: float in [25.0, 30.0, 35.0]:
		touches = 0; var n := 0; var deepest := 0.0; var deepest_side := 0.0
		for road in level.roads:
			var next_m := 0.0
			for s in road.slices:
				if s.at_m < next_m or not s.has_floor: continue
				next_m = s.at_m + 12.0
				for side: float in [-1.0, 1.0]:
					for up: float in [4.0, 10.0]:
						b.go_to(s.place + Vector3.UP * 0.51)
						b.linear_velocity = (s.right * side + s.way).normalized() * speed + Vector3.UP * up
						var was_over := false; var seen := 0.0; var from_top := false
						for t in 400:
							var before := b.global_position
							await get_tree().process_frame
							if b.global_position.distance_to(before) > 3.0:
								break
							var p := b.get_global_transform_interpolated().origin
							var hit := level._lawn.intersect_segment(p + Vector3.UP * 100.0, p + Vector3.DOWN * 0.5)
							if hit:
								if not seen: from_top = was_over
								seen = maxf(seen, hit.position.y - (p.y - 0.5))
							elif seen: break
							was_over = not level._lawn.intersect_segment(p, p + Vector3.DOWN * 100.0).is_empty()
						if seen:
							n += 1
							if from_top: deepest = maxf(deepest, seen)
							else: deepest_side = maxf(deepest_side, seen)
		print("IMAGE %d m/s : %d contacts, %d billes vues dedans, enfoncees de %.2f m au plus par-dessus ; %.2f m sous le dessus par le cote d'un ravin" % [speed, touches, n, deepest, deepest_side])
	get_tree().physics_frame.disconnect(_count_touch)

## Along both edges of the whole path, the finger pushing towards the edge. Wrong: lost on the lawn while it is over the floor, or while touching it.
func _roll(step: float) -> void:
	var k := 0
	for speed: float in [0.0, 10.0, 25.0, 30.0, 35.0]:
		var n := 0; var over := 0; var wrong := 0; var kept := 0
		for road in level.roads:
			var next_m := 0.0
			for s in road.slices:
				if s.at_m < next_m or not s.has_floor: continue
				next_m = s.at_m + step
				for side: float in [-1.0, 1.0]:
					for sense: float in [1.0, -1.0]:
						for angle: float in [3.0, 15.0]:
							k += 1
							if k % parts != part: continue
							n += 1
							var way := (s.way * sense * cos(deg_to_rad(angle)) + s.right * side * sin(deg_to_rad(angle))).normalized()
							b.go_to(s.get_corner(side) - s.right * side * (0.55 if speed else 0.1) + Vector3.UP * 0.51)
							c.place_behind(atan2(-way.x, -way.z))
							b.linear_velocity = way * speed
							var is_lost := false
							for t in 180:
								if speed: b.push(Vector2(4.0 * side * sense, 0.0))
								await get_tree().physics_frame
								var p := b.global_position
								if level.is_in_lawn(p):
									is_lost = true
									var near := level._find_nearest(p)
									var out := absf((p - near.place).dot(near.right)) - near.half_m
									if b.get_floor_material() or (out < 0.0 and near.has_floor and p.y > near.place.y and absf((p - near.place).dot(near.way)) < 0.5):
										wrong += 1
										print("  TORT %s %.1f m cote %d sens %d, %d deg : %s dehors %.2f" % [road.name, s.at_m, side, sense, angle, p, out])
									break
								if level.is_fallen(p):
									is_lost = true
									break
							over += int(is_lost)
							kept += int(not is_lost)
		print("BORDS %d m/s : %d roulees, %d restent, %d passent le bord ou le mur et sont perdues, %d comptees a tort" % [speed, n, kept, over, wrong])
