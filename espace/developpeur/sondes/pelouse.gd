# Flights over the island at 25, 30 and 35 m/s, from everywhere on the path, without applying the lawn rule: which ones would it count wrongly?
# Copy with pelouse.tscn in jeu/tests/ of a copy of jeu/ whose tutoriel.json has "decor": "res://art/ile.tscn".
# godot --headless --path COPY --fixed-fps 60 res://tests/pelouse_sonde.tscn -- part=0/6 [pas=4] [monte=14,17] [temoin=1.2]
extends Node3D
const SPEEDS: Array[float] = [25.0, 30.0, 35.0]
var ups: Array[float] = [3.0, 6.0, 9.0, 12.0]
var b: RigidBody3D
var level: Level

func _ready() -> void:
	var part := 0; var parts := 1; var step := 4.0; var lift := 0.0
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p[0] == "part": part = int(p[1].split("/")[0]); parts = int(p[1].split("/")[1])
		if p[0] == "pas": step = float(p[1])
		if p[0] == "monte": ups.assign(Array(p[1].split(",")).map(func(up: String) -> float: return float(up)))
		if p[0] == "temoin": lift = float(p[1])  # the lawn that much too high: must find some TORT
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	game.set_physics_process(false)
	b = game.get_node("Bille")
	if lift:
		game.level.get_node("Ile").position.y += lift
		game.level._find_lawn()
	level = game.level
	print("PELOUSE triangles : ", level._lawn.get_faces().size() / 3 if level._lawn else 0)
	var k := 0
	for speed in SPEEDS:
		var n := {"pose": 0, "pose_pelouse": 0, "perdu_pelouse": 0, "dont_par_le_cote": 0, "perdu_vide": 0, "autre": 0}
		var deepest := 0.0
		var earlier := 0.0
		for road in level.roads:
			var next_m := 0.0
			for s in road.slices:
				if s.at_m < next_m or not s.has_floor: continue
				next_m = s.at_m + step
				for turn in 12:
					for up in ups:
						k += 1
						if k % parts != part: continue
						var way := s.way.rotated(Vector3.UP, turn * TAU / 12.0)
						var r := await _fly(s.place + Vector3.UP * 0.51, way * speed + Vector3.UP * up)
						n[r.kind] += 1
						n.dont_par_le_cote += int(r.side)
						deepest = maxf(deepest, r.deep)
						earlier = maxf(earlier, r.late_s)
						if r.kind == "pose_pelouse":
							print("TORT %s %.1f m, tourne %d, %d m/s, monte %d : %s" % [road.name, s.at_m, turn * 30, speed, up, r])
		print("VOLS %d m/s : %s ; touchee par-dessus, enfoncee de %.2f m au plus ; ancienne regle jusqu'a %.2f s plus tard" % [speed, n, deepest, earlier])
	get_tree().quit(0)

func _fly(from: Vector3, speed: Vector3) -> Dictionary:
	b.go_to(from)
	b.linear_velocity = speed
	var r := {"kind": "autre", "deep": 0.0, "side": false, "late_s": 0.0}
	var touched := -1
	var was_over := false  # lawn straight under the ball one step before: it comes from above, not through the side of a ravine
	for t in 720:
		await get_tree().physics_frame
		var p := b.global_position
		if touched < 0 and level.is_in_lawn(p):
			touched = t
			var hit := level._lawn.intersect_segment(p + Vector3.UP * 100.0, p + Vector3.DOWN * 0.5)
			r["deep" if was_over else "deep_side"] = hit.position.y - (p.y - 0.5)
			r.side = not was_over
			r.at = p
		was_over = not level._lawn.intersect_segment(p, p + Vector3.DOWN * 100.0).is_empty()
		var near := level._find_nearest(p)
		if p.y - 0.5 < near.place.y - near.point.chute:
			r.kind = "perdu_pelouse" if touched >= 0 else "perdu_vide"
			if touched >= 0: r.late_s = (t - touched) / 120.0
			return r
		if t > 12 and b.get_floor_material() and p.y - 0.5 < near.place.y + 0.3:
			r.kind = "pose_pelouse" if touched >= 0 else "pose"
			r.land = p
			return r
	return r
