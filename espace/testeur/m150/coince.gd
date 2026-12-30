# Two moments where the user stood still against a wall, again, with the same fingers. One line for each play.
extends Node3D

const COMING_S := 0.6
const STILL_MPS := 0.3


func _ready() -> void:
	var plays: Array = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	var ball: RigidBody3D = game.get_node("Bille")
	var camera: Camera3D = game.get_node("Camera")
	await get_tree().physics_frame
	game.set_physics_process(false)
	for play: Dictionary in plays:
		var place := Vector3(play.place[0], play.place[1], play.place[2])
		var speed := Vector3(play.vitesse[0], play.vitesse[1], play.vitesse[2])
		ball.go_to(place)
		ball._deaf_s = 0.0
		camera.place_behind(play.cap)
		ball.since_pull_s = play.depuis_tiree
		var run := 0
		var longest := 0
		var where := Vector3.ZERO
		var way := []
		var touches := 0  # steps against a wall
		for tick in range(roundi(-COMING_S * 120.0), roundi(play.duree * 120.0)):
			var pushed := Vector2.ZERO
			while play.gestes and play.gestes[0][0] * 120.0 <= tick:
				var gesture: Array = play.gestes.pop_front()
				pushed += Vector2(gesture[1], gesture[2])
			if pushed:
				ball.push(pushed)
			if tick <= 0:
				ball.global_position = place
				ball.linear_velocity = speed
				ball.aim = Vector3(speed.x, 0.0, speed.z)
			await get_tree().physics_frame
			if tick < 0:
				continue
			var state := PhysicsServer3D.body_get_direct_state(ball.get_rid())
			for k in state.get_contact_count():
				if absf(state.get_contact_local_normal(k).y) < 0.7:
					touches += 1
					break
			if tick % 12 == 0:
				way.append([snappedf(ball.global_position.x, 0.01), snappedf(ball.global_position.z, 0.01)])
			run = run + 1 if ball.linear_velocity.length() < STILL_MPS else 0
			if run > longest:
				longest = run
				where = ball.global_position
		print("COINCE ", JSON.stringify({"nom": play.nom, "arret_s": longest / 120.0, "x": where.x, "z": where.z, "touche": touches, "route": way}))
	get_tree().quit()
