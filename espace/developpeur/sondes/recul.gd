# Plays again the gestures of the user from one moment of a recording, with the real physics and the present camera.
# Copy with recul.tscn in a copy of jeu/tests/, then see recul.py, which writes the file and calls this.
extends Node3D


func _ready() -> void:
	var play: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var main: Node3D = load("res://principal.tscn").instantiate()
	add_child(main)
	var ball: RigidBody3D = main.get_node("Bille")
	var camera: Camera3D = main.get_node("Camera")
	for name: String in play.reglages:
		ball.settings.set(name, play.reglages[name])
	await get_tree().physics_frame
	ball.go_to(Vector3(play.place[0], play.place[1], play.place[2]))
	ball._deaf_s = 0.0
	camera.place_behind(play.cap)
	ball.linear_velocity = Vector3(play.vitesse[0], 0.0, play.vitesse[1])
	ball.aim = Vector3(play.vitesse[0], 0.0, play.vitesse[1])
	ball.since_pull_s = play.depuis_tiree
	var tick := 0
	while tick < play.duree * 120.0:
		var pushed := Vector2.ZERO
		while play.gestes and play.gestes[0][0] * 120.0 <= tick:
			var gesture: Array = play.gestes.pop_front()
			pushed += Vector2(gesture[1], gesture[2])
		if pushed:
			ball.push(pushed)
		await get_tree().physics_frame
		tick += 1
		if tick % 12 == 0:
			var speed := Vector2(ball.linear_velocity.x, ball.linear_velocity.z).rotated(camera.heading)
			print("RECUL %.2f %.1f %.1f %.2f %.2f %.0f" % [play.debut + tick / 120.0, ball.global_position.x, ball.global_position.z, -speed.y, speed.x, rad_to_deg(camera.heading)])
	get_tree().quit()
