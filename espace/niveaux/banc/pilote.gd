# Drives a draft level with the player's own gestures (up to 290 px in 0.12 s, every 0.32 s), and says the time, the speeds and the falls.
# monde=FILE voie=FILE of [x, z, speed wanted on the way there] ; part=0.8: wants 80 % of these speeds ; ecart=0.3: starts 0.3 m aside
extends Node3D

const EVERY_TICKS := 38
const TOUCHES := 7
const LONGEST_PX := 290.0


func _ready() -> void:
	var scene := "res://banc/monde.tscn"  # scene=res://niveaux/tutoriel.tscn: the real level
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("scene="): scene = argument.trim_prefix("scene=")
	var way: Array = []
	var part := 1.0
	var aside := 0.0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("voie="): way = JSON.parse_string(FileAccess.get_file_as_string(argument.trim_prefix("voie=")))
		if argument.begins_with("part="): part = float(argument.trim_prefix("part="))
		if argument.begins_with("ecart="): aside = float(argument.trim_prefix("ecart="))
	var lips := {}  # name -> [x, z]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("sauts="):
			for jump in argument.trim_prefix("sauts=").split(","):
				lips[jump.get_slice(":", 0)] = [float(jump.get_slice(":", 1)), float(jump.get_slice(":", 5))]
	var jumped: Array[String] = []
	var game: Node3D = load(scene).instantiate()
	add_child(game)
	var ball: RigidBody3D = game.get_node("Bille")
	ball.global_position.x += aside
	var points: Array[Vector2] = []
	for each: Array in way:
		points.append(Vector2(each[0], each[1]))
	var next := 1
	var falls: Array[String] = []
	var said: Array[String] = []
	var travel := Vector2.ZERO
	var before := ball.global_position
	var tick := 0
	var top := 0.0
	var last_tick := 0
	while tick < 120 * 110 and next < points.size() and falls.size() < 12:
		await get_tree().physics_frame
		tick += 1
		var place := Vector2(ball.global_position.x, ball.global_position.z)
		var speed := Vector2(ball.linear_velocity.x, ball.linear_velocity.z)
		if ball.global_position.distance_to(before) > 1.0:
			falls.append("%.0f,%.0f" % [before.x, before.z])
			next = 1
			for i in range(1, points.size()):  # the leg where the relay stands
				if Geometry2D.get_closest_point_to_segment(place, points[i - 1], points[i]).distance_to(place) < Geometry2D.get_closest_point_to_segment(place, points[next - 1], points[next]).distance_to(place):
					next = i
		for lip: String in lips:
			if absf(place.x - lips[lip][0]) < 5.0 and before.z > lips[lip][1] and place.y <= lips[lip][1]:
				jumped.append("%s %.1f" % [lip, speed.length()])
		before = ball.global_position
		top = maxf(top, speed.length())
		var leg := points[next] - points[next - 1]
		var along := (place - points[next - 1]).dot(leg.normalized())
		if along > leg.length() - 1.2:
			said.append("%s:%.1fs v%.1f max%.1f" % [str(points[next]), tick / 120.0, speed.length(), top])
			top = 0.0
			last_tick = tick
			next += 1
			continue
		if tick - last_tick > 120 * 15:
			falls.append("bloque %.0f,%.0f" % [place.x, place.y])
			break
		var phase := tick % EVERY_TICKS
		if phase == 0:
			# Aims a little ahead on the leg; brakes when the next leg asks for less.
			var target := points[next - 1] + leg.normalized() * minf(along + 2.0 + 0.45 * speed.length(), leg.length())
			var wanted: float = way[next][2] * part
			if next + 1 < points.size():
				var slower: float = way[next + 1][2] * part
				wanted = minf(wanted, sqrt(slower * slower + 2.0 * 6.0 * maxf(0.0, leg.length() - along - 1.5)))
			var missing := (target - place).normalized() * wanted - speed
			travel = (missing / ball.settings.push_mps_per_pixel).limit_length(LONGEST_PX).rotated(ball.camera.get_push_heading())
		if phase < TOUCHES * 2 and phase % 2 == 0:
			ball.push(travel / TOUCHES)
	print("PILOTE part %.2f ecart %.1f : %s %.1f s, %d chutes %s" % [part, aside, "ARRIVE" if next >= points.size() else "PAS ARRIVE", tick / 120.0, falls.size(), falls])
	print("  vitesse aux levres : ", ", ".join(jumped))
	print("  " + " | ".join(said))
	get_tree().quit(0)
