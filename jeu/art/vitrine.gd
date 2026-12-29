# Shows every material and the ball, seen as in the game: a path over the void, one material every 8 m. To look at, not to play.
extends Node3D

const MATERIAL_NAMES: Array[String] = ["herbe", "bois", "granit", "quartz", "plastique"]
const PART_M := 8.0
const WIDTH_M := 6.0
const RADIUS := 0.5
const SPEED := 12.0
const CAMERA_OFFSET := Vector3(0.0, 3.5, 7.0)

@onready var ball: MeshInstance3D = $Bille
@onready var camera: Camera3D = $Camera


func _ready() -> void:
	for i in MATERIAL_NAMES.size():
		var z := -PART_M * i
		add_box(MATERIAL_NAMES[i], Vector3(WIDTH_M, 1.0, PART_M), Vector3(0.0, -0.5, z))
		add_box("quartz", Vector3(0.4, 0.5, PART_M), Vector3(-WIDTH_M / 2 - 0.2, 0.05, z))
		if i % 2 == 0:  # the other side is open on the void every second part
			add_box("granit", Vector3(0.4, 1.2, PART_M), Vector3(WIDTH_M / 2 + 0.2, 0.1, z))
		add_box(MATERIAL_NAMES[(i + 2) % MATERIAL_NAMES.size()], Vector3(1.2, 1.2, 1.2), Vector3(-2.3, 0.6, z - 1.0))


func _process(delta: float) -> void:
	var weave := cos(ball.position.z * 0.4) * 0.35
	var step := Vector3(weave, 0.0, -1.0).normalized() * SPEED * delta
	if ball.position.z < -PART_M * MATERIAL_NAMES.size() + 6.0:
		step = Vector3.ZERO
	else:
		ball.rotate(step.cross(Vector3.DOWN).normalized(), step.length() / RADIUS)
	ball.position += step
	camera.position = ball.position + CAMERA_OFFSET
	camera.look_at(ball.position)


func add_box(material_name: String, size: Vector3, place: Vector3) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = size
	box.material_override = load("res://art/matieres/%s.tres" % material_name)
	box.position = place
	add_child(box)
