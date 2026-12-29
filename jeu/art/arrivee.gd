# The finish: one tall pole with a flag at its top, seen from far. When the ball arrives, the flag slides down to it and paper flies.
# The origin is the foot of the pole, on the ground. The pole is 0.25 m in radius. Nothing here touches the ball: the level holds it, and tells when it arrives.
extends Node3D

const DURATION_S := 1.6
const SLIDE_S := 0.7
const FLAG_UP_M := 6.3
const FLAG_DOWN_M := 2.6  # above the ball, in the picture of the camera behind it
const BOUNCE_M := 0.45
const PIECE_COUNT := 90
const PIECE_M := Vector2(0.3, 0.2)
const PIECE_COLOURS: Array[Color] = [Color("f2b71f"), Color("f7edd6"), Color("257ebd"), Color("53ab47")]  # no red: it is for the ball

## Without effect since the line and the cup are gone. The rules of the game still set them.
var passage_m := 10.0
var court_m := 12.0

var _age_s := DURATION_S

@onready var _flag: MeshInstance3D = $Modele/Drapeau
@onready var _paper: ShaderMaterial = $Confettis.material_override


func _ready() -> void:
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://art/toile.gdshader")
	var painted: BaseMaterial3D = _flag.mesh.surface_get_material(0)
	cloth.set_shader_parameter("picture", painted.albedo_texture)
	_flag.material_override = cloth
	_flag.position.y = FLAG_UP_M
	_cut_paper()


## Short and joyful: the flag slides down the pole and bounces once, paper flies from the foot. Called again, it starts again.
func celebrate() -> void:
	_age_s = 0.0


## Back to the top, for a new game.
func raise_flag() -> void:
	_age_s = DURATION_S
	_paper.set_shader_parameter("progress", 1.0)
	_flag.position.y = FLAG_UP_M


func _process(delta: float) -> void:
	if _age_s >= DURATION_S:
		return
	_age_s = minf(_age_s + delta, DURATION_S)
	_paper.set_shader_parameter("progress", _age_s / DURATION_S)
	var share := minf(_age_s / SLIDE_S, 1.0)
	var after := clampf((_age_s - SLIDE_S) / 0.4, 0.0, 1.0)
	_flag.position.y = lerpf(FLAG_UP_M, FLAG_DOWN_M, share * share) + BOUNCE_M * 4.0 * after * (1.0 - after)


func _cut_paper() -> void:
	var piece := QuadMesh.new()
	piece.size = PIECE_M
	var pieces := MultiMesh.new()
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.use_colors = true
	pieces.mesh = piece
	pieces.instance_count = PIECE_COUNT
	for i in PIECE_COUNT:
		pieces.set_instance_transform(i, Transform3D.IDENTITY)
		pieces.set_instance_color(i, PIECE_COLOURS[i % PIECE_COLOURS.size()])
	$Confettis.multimesh = pieces
