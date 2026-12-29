extends Node3D
@onready var b: RigidBody3D = $Principal/Bille
@onready var c: Camera3D = $Principal/Camera
func _ready() -> void:
	for deg: float in [70.0, 80.0, 86.0]:
		for speed: float in [9.0, 11.9]:
			var n := 0; var hops := 0; var worst := 0.0
			for start in 60:
				b.go_to(Vector3(-7.0, 0.5, 0.25 + start * 0.0017))
				c.place_behind(0.0)
				for t in 20: await get_tree().physics_frame
				b.linear_velocity = Vector3(0, 0, -speed).rotated(Vector3.UP, deg_to_rad(deg))
				var high := 0.0
				for t in 90:
					await get_tree().physics_frame
					high = maxf(high, b.global_position.y - 0.5)
				n += 1
				if high > 0.01: hops += 1
				worst = maxf(worst, high)
			print("%d deg %.1f m/s : %d sauts sur %d, pire %.0f mm" % [deg, speed, hops, n, worst * 1000])
	get_tree().quit()
