# Jumps and slopes: the ball is pushed with the player's gestures (290 px in 0.12 s every 0.32 s), then flies. One line per case.
# monde=FILE elan=metres of flat run before the ramp foot (z = 0) ; stop=1: no finger once on the ramp
extends Node3D

func _ready() -> void:
	var run_up := 20.0
	var lip := -10.0
	var hold := false
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("elan="): run_up = float(argument.trim_prefix("elan="))
		if argument.begins_with("levre="): lip = float(argument.trim_prefix("levre="))
		if argument == "stop=1": hold = true
	var game: Node3D = load("res://banc/monde.tscn").instantiate()
	add_child(game)
	var ball: RigidBody3D = game.get_node("Bille")
	ball.go_to(Vector3(0, 0.5, run_up))
	var tick := 0
	var foot := 0.0
	var top := 0.0
	var at_lip := Vector3.ZERO
	var lip_y := 0.0
	var landing := 0.0
	var landing_mps := 0.0
	var highest := 0.0
	while tick < 120 * 12:
		await get_tree().physics_frame
		tick += 1
		var place := ball.global_position
		var speed := ball.linear_velocity
		if place.z > lip and not (hold and place.z < 0.0) and tick > 30:
			var phase := (tick % 38) / 14.4
			if phase < 1.0:
				ball.push(Vector2(0, -290.0 / 14.4))
		if foot == 0.0 and place.z < 0.0:
			foot = -speed.z
		if at_lip == Vector3.ZERO and place.z < lip:
			at_lip = speed
			lip_y = place.y
		if at_lip != Vector3.ZERO:
			highest = maxf(highest, place.y - lip_y)
			var ray := PhysicsRayQueryParameters3D.create(place, place + Vector3.DOWN * 0.56, 1, [ball.get_rid()])
			if place.z < lip - 0.7 and (get_world_3d().direct_space_state.intersect_ray(ray) or place.y < -20):
				landing = lip - place.z
				landing_mps = -speed.z
				break
	print("pied %.1f  levre %.1f (haut %.1f)  monte %.2f  vol %.1f m  pose a %.1f m/s" % [foot, -at_lip.z, at_lip.y, highest, landing, landing_mps])
	get_tree().quit(0)
