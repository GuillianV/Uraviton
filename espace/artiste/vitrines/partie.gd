# The finish in the real game: the real ball, camera and screens of principal.tscn, on a flat path of 10 m. The pole stops the ball. Prints when it is touched.
extends Node3D

const START_M := 48.0
const PUSH := 14.0
const POLE_M := 0.25
const TOUCH_M := 0.8  # from the axis of the pole to the middle of the ball

var _is_done := false
var _time_s := 0.0


func _ready() -> void:
	$Principal/Terrain.free()
	var finish: Node3D = load("res://art/arrivee.tscn").instantiate()
	finish.name = "Arrivee"
	add_child(finish)
	var pole := StaticBody3D.new()
	var round := CollisionShape3D.new()
	round.shape = CylinderShape3D.new()
	round.shape.radius = POLE_M
	round.shape.height = 8.0
	round.position.y = 4.0
	pole.add_child(round)
	add_child(pole)
	var length: float = 70.0 + finish.court_m
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(finish.passage_m, 1.0, length)
	var look := MeshInstance3D.new()
	look.mesh = BoxMesh.new()
	look.mesh.size = shape.shape.size
	look.mesh.material = load("res://art/matieres/herbe.tres")
	ground.position = Vector3(0, -0.5, 70.0 - length / 2.0)
	ground.add_child(shape)
	look.name = "Dessin"  # the ball asks its floor for its matter
	shape.add_child(look)
	add_child(ground)
	var shift := Vector3(0, 0, START_M - 15.0)
	$Principal/Bille.position += shift
	$Principal/Camera.position += shift


func _physics_process(delta: float) -> void:
	_time_s += delta
	var ball: RigidBody3D = $Principal/Bille
	if not _is_done:
		if _time_s > 0.5:
			ball.apply_central_force(Vector3.FORWARD * PUSH)
		$Principal/EcranJeu.show_time(_time_s)
		if ball.global_position.z < TOUCH_M:
			_is_done = true
			ball.linear_damp = 2.5  # the game has to hold the ball
			print("touched at ", _time_s, " s, speed ", ball.linear_velocity.length())
			$Arrivee.celebrate()
			$Resultat.show_result(_time_s)
			$Principal/EcranJeu.hide()
			$Principal/Panneau.hide()
	elif Engine.get_physics_frames() % 60 == 0:
		print("after ", _time_s, " s: z ", ball.global_position.z, " y ", ball.global_position.y)
