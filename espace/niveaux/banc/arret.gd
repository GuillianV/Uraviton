# On a flat floor, with the player's gestures (290 px in 0.12 s every 0.32 s): room to stop by pulling, and room to turn by 90 degrees.
# One line per speed. "devant" is counted from the first pixel of the gesture; the time to see and decide comes on top.
extends Node3D

const TOUCHES := 14.4
const EVERY := 38

func _ready() -> void:
	var game: Node3D = load("res://banc/monde.tscn").instantiate()
	add_child(game)
	var ball: RigidBody3D = game.get_node("Bille")
	for wanted: float in [6.0, 8.0, 10.0, 12.0, 14.0]:
		for way: Vector2 in [Vector2(0, 1), Vector2(1, 0), Vector2(0.7, 0.7)]:
			ball.go_to(Vector3(0, 0.5, 90))
			game.get_node("Camera").place_behind(0.0)
			var tick := 0
			while tick < 40 or -ball.linear_velocity.z < wanted:
				await get_tree().physics_frame
				tick += 1
				if tick > 30 and tick % EVERY < TOUCHES:
					ball.push(Vector2(0, -290.0 / TOUCHES))
				if tick > 3000: break
			for _i in 25:  # what the last gesture still owed
				await get_tree().physics_frame
			var from := ball.global_position
			var first := -ball.linear_velocity.z
			var farthest := 0.0
			tick = 0
			while -ball.linear_velocity.z > 0.3 and tick < 600:
				if tick % EVERY < TOUCHES:
					ball.push(way.normalized() * 290.0 / TOUCHES)
				await get_tree().physics_frame
				tick += 1
				farthest = from.z - ball.global_position.z
			var name := "arret" if way.x == 0 else ("virage" if way.y == 0 else "virage en freinant")
			print("%s depuis %.1f m/s : %.1f m devant, %.1f m de cote, %.1f s, sort a %.1f m/s" % [name, first, farthest, ball.global_position.x - from.x, tick / 120.0, Vector2(ball.linear_velocity.x, ball.linear_velocity.z).length()])
	get_tree().quit(0)
