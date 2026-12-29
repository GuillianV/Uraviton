# The slowest speed at the foot of each kicker that still crosses the gap, without a finger: the ball is launched straight, every 0.5 m/s.
# monde=FILE sauts=name:x:z_foot:height:z_landing:z_lip,...
extends Node3D

func _ready() -> void:
	var scene := "res://banc/monde.tscn"  # scene=res://niveaux/tutoriel.tscn: the real level
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("scene="): scene = argument.trim_prefix("scene=")
	var game: Node3D = load(scene).instantiate()
	add_child(game)
	game.set_physics_process(false)
	var ball: RigidBody3D = game.get_node("Bille")
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("sauts="):
			continue
		for jump in argument.trim_prefix("sauts=").split(","):
			var p := jump.split(":")
			var line := ""
			for half in range(6, 33):
				ball.go_to(Vector3(float(p[1]), float(p[3]) + 0.5, float(p[2]) + 0.6))
				await get_tree().physics_frame
				ball.linear_velocity = Vector3(0, 0, -half / 2.0)
				ball.angular_velocity = Vector3(-half, 0, 0)
				var lip := 0.0
				var landed := 0.0
				for _i in 360:
					await get_tree().physics_frame
					var place := ball.global_position
					if lip == 0.0 and place.z < float(p[5]):
						lip = -ball.linear_velocity.z
					if lip > 0.0 and place.z < float(p[5]) - 0.7 and place.y < 0.56:
						landed = place.z
						break
				if lip > 0.0:
					line += " %.1f(levre %.1f):%.1fm%s" % [half / 2.0, lip, float(p[5]) - landed, "" if landed <= float(p[4]) and landed != 0.0 else "X"]
			print("SAUT ", p[0], " trou %.1f m :" % (float(p[5]) - float(p[4])), line)
	get_tree().quit(0)
