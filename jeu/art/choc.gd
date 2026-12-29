# The picture of a hit, at the place touched: short, larger when stronger, nothing for a graze.
extends Node3D

const SHORTEST_S := 0.18
const LONGEST_S := 0.34
const SMALLEST_M := 0.9
const LARGEST_M := 2.6
const OFF_THE_WALL_M := 0.05
const TURN_TO_CAMERA := 0.6  # 0 lies flat on the wall, thin when the wall is seen from the side; 1 faces the player

var _progress := 1.0
var _duration_s := SHORTEST_S

# The picture is always drawn, empty between two hits: its shader is ready before the first one, which would freeze the game.
@onready var _picture: MeshInstance3D = $Dessin
@onready var _matter: ShaderMaterial = _picture.material_override


## normal: from the wall to the ball. speed_mps: the speed lost against the wall.
func play(place: Vector3, normal: Vector3, speed_mps: float) -> void:
	var force := ImpactForce.measure(speed_mps)
	if force == 0.0:
		return
	var to_player := place.direction_to(get_viewport().get_camera_3d().global_position)
	var facing := normal.lerp(to_player, TURN_TO_CAMERA).normalized()
	var up := Vector3.UP if absf(facing.y) < 0.95 else Vector3.FORWARD
	var width := lerpf(SMALLEST_M, LARGEST_M, force)
	_picture.global_transform = Transform3D(Basis.looking_at(-facing, up).scaled_local(Vector3.ONE * width), place + normal * OFF_THE_WALL_M)
	_matter.set_shader_parameter("force", force)
	_matter.set_shader_parameter("turn", randf())
	_duration_s = lerpf(SHORTEST_S, LONGEST_S, force)
	_progress = 0.0
	_matter.set_shader_parameter("progress", _progress)


func _process(delta: float) -> void:
	if _progress < 1.0:
		_progress = minf(_progress + delta / _duration_s, 1.0)
		_matter.set_shader_parameter("progress", _progress)
