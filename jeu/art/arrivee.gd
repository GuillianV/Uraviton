# The finish: a checked line across the path, a banner on each side, and a big cup at the end. The ball arrives towards -z.
# The origin is the middle of the front edge of the line, on the ground. Nothing here touches the ball: the level holds it, and tells when it arrives.
extends Node3D

const DURATION_S := 1.4
const HOP_M := 0.9
const HOP_S := 0.62
const SQUASH := 0.22
const LINE_M := 3.0
const LINE_ABOVE_M := 0.02
const POST_HALF_M := 0.68  # from the middle of a post to the side of the path
const BASE_HALF_M := 2.27
const PIECE_COUNT := 90
const PIECE_M := Vector2(0.36, 0.24)
const PIECE_COLOURS: Array[Color] = [Color("f2b71f"), Color("f7edd6"), Color("257ebd"), Color("53ab47")]  # no red: it is for the ball

## The width of the path at the line. The posts stand just outside.
@export_range(4.0, 16.0) var passage_m := 10.0
## From the line to the end of the path. The cup stands just after.
@export_range(4.0, 40.0) var court_m := 12.0

var _age_s := DURATION_S

@onready var _cup: Node3D = $Modele/Coupe
@onready var _paper: ShaderMaterial = $Confettis.material_override
@onready var _cup_rest: Vector3


func _ready() -> void:
	var middle := Vector3(0.0, 0.0, -court_m - BASE_HALF_M)
	$Modele/Socle.position = middle
	_cup_rest = middle + Vector3(0.0, 1.1, 0.0)
	_cup.position = _cup_rest
	$Confettis.position = middle
	_place_banners()
	_lay_line()
	_cut_paper()


## Short and joyful: the cup hops, paper flies on both sides of it. Called again, it starts again.
func celebrate() -> void:
	_age_s = 0.0


func _process(delta: float) -> void:
	if _age_s >= DURATION_S:
		return
	_age_s = minf(_age_s + delta, DURATION_S)
	_paper.set_shader_parameter("progress", _age_s / DURATION_S)
	# Down on its feet, up, then two smaller and smaller squashes when it lands.
	var share := _age_s / HOP_S
	var height := 4.0 * share * (1.0 - share) if share < 1.0 else 0.0
	var after_s := _age_s - HOP_S
	var stretch := SQUASH * 0.5 * height if after_s < 0.0 else -SQUASH * exp(-after_s * 6.0) * sin(after_s * 16.0)
	if _age_s >= DURATION_S:
		stretch = 0.0
	_cup.position = _cup_rest + Vector3.UP * HOP_M * height
	_cup.rotation.y = TAU * smoothstep(0.0, 1.0, share)
	_cup.scale = Vector3(1.0 - stretch * 0.5, 1.0 + stretch, 1.0 - stretch * 0.5)


func _place_banners() -> void:
	var cloth_matter := ShaderMaterial.new()
	cloth_matter.shader = preload("res://art/toile.gdshader")
	var painted: BaseMaterial3D = $Modele/Toile.mesh.surface_get_material(0)
	cloth_matter.set_shader_parameter("picture", painted.albedo_texture)
	$Modele/Toile.material_override = cloth_matter
	for part: MeshInstance3D in [$Modele/Mat, $Modele/Toile]:
		part.position = Vector3(passage_m / 2.0 + POST_HALF_M, 0.0, 0.0)
		var other := part.duplicate() as MeshInstance3D
		other.position.x = -part.position.x
		other.rotation.y = PI
		$Modele.add_child(other)


func _lay_line() -> void:
	var line := PlaneMesh.new()
	line.size = Vector2(passage_m, LINE_M)
	$Ligne.mesh = line
	$Ligne.position = Vector3(0.0, LINE_ABOVE_M, -LINE_M / 2.0)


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
		pieces.set_instance_color(i, PIECE_COLOURS[(i / 2) % PIECE_COLOURS.size()])
	$Confettis.multimesh = pieces
