# A ball pushed over the edge comes back to the start, still, in less than a second, with the camera behind it.
extends Node3D

const EDGE_X_M := 20.0
const LONGEST_FALL_S := 1.0

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera


func _ready() -> void:
	var start := _ball.global_position
	var failures := PackedStringArray()
	var is_over := false
	var fall_s := 0.0
	var time_s := 0.0
	while time_s < 15.0 and not (is_over and _ball.global_position.x < 1.0):
		if not is_over:
			# To the right of the ground, wherever the camera looks.
			_ball.push(Vector2(3, 0).rotated(_camera.heading))
		await get_tree().physics_frame
		time_s += get_physics_process_delta_time()
		is_over = is_over or _ball.global_position.x > EDGE_X_M
		fall_s += get_physics_process_delta_time() if is_over else 0.0
	print("MESURE temps entre le bord et le retour au départ : %.2f s" % fall_s)
	if not is_over or fall_s > LONGEST_FALL_S:
		failures.append("la chute ramène au départ en moins d'une seconde")
	for step in 60:
		await get_tree().physics_frame
	if _ball.global_position.distance_to(start) > 0.05:
		failures.append("la bille reste au départ après son retour")
	if absf(_camera.heading) > 0.01:
		failures.append("la caméra revient derrière la bille")
	for failure in failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if failures else 0)
