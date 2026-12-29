# The island of version E (ground baked by Cycles, no live shadow but that of the ball), full of grass that moves in the wind.
# Everything that moves does so in a shader. Nothing of it stands on the path.
extends "res://vitrines/cuisson/ile_cuite.gd"

const HERE := "res://vitrines/vivant/"
## The one number for a slower phone: 1 all the grass, 0.5 every second clump, 0 none.
@export_range(0.0, 1.0) var density := 1.0

const CELL_M := 8.0
const NEAR_M := 12.0  # from the camera to the middle of a cell: farther, each blade is one triangle instead of two
const SEEN_M := 44.0
const SIMPLER := 0.2  # DETAIL of the island of today is 0.27: the triangles saved here pay for the grass
const PER_CLUMP := 6  # numbers for each clump in herbe.bin: x, y, z, degrees, height, flower or not
const FOOT := Color(0.275, 0.48, 0.21)  # the lawn as it is on the screen, before the light
const FRESH := Color(0.41, 0.69, 0.19)
const DRY := Color(0.54, 0.72, 0.22)
## file -> [metres at the top, from this height, top]: what moves, and how much
const SWAYS := {"sapin": [0.16, 0.9, 5.0], "sapin_touffu": [0.16, 0.9, 5.5], "chene": [0.20, 1.6, 4.5], "chene_large": [0.20, 1.6, 5.0],
	"buisson": [0.10, 0.1, 1.3], "fougere": [0.16, 0.05, 0.8], "fleurs": [0.13, 0.1, 1.3]}
const SHADED := ["fougere", "fleurs", "pierres"]

var _seen_materials := {}


func _ready() -> void:
	_light = JSON.parse_string(FileAccess.get_file_as_string(HERE + "lumiere.json"))
	_ground = _open("lumiere_sol.webp")
	_feet = _open("lumiere_pieds.webp")
	var groups := {}
	for thing: Array in JSON.parse_string(FileAccess.get_file_as_string(HERE + "decor.json")).objets:
		_add_to(groups, thing)
	for key: Array in groups:
		_add_all(key[0], groups[key])
		var look: MultiMeshInstance3D = get_child(-1)
		look.material_override = _get_seen(key[0].get_file())
		look.lod_bias = SIMPLER
	_sow()
	_add_butterflies()


func _open(file: String, is_tiled := false) -> Texture2D:
	var picture := Image.load_from_file(HERE + file)
	if is_tiled:
		picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


func _get_seen(file: String) -> ShaderMaterial:
	if file not in _seen_materials:
		var values := _get_lights()
		values.merge({"picture": _open("couleurs.png"), "feet": _feet, "warmth": WARMTH, "is_low": file in SHADED})
		if file in SWAYS:
			values.merge({"sway_m": SWAYS[file][0], "from_m": SWAYS[file][1], "top_m": SWAYS[file][2]})
		_seen_materials[file] = _make_material("objets", values)
	return _seen_materials[file]


func _get_lights() -> Dictionary:
	var sun: DirectionalLight3D = load("res://art/soleil.tscn").instantiate()
	var way := sun.basis.z
	sun.free()
	return {"zone": _get_zone(), "sun_way": way, "sun": SUN, "sky": SKY, "back": _get_back("sol")}


func _make_material(shader: String, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(HERE + shader + ".gdshader")
	for value: String in values:
		material.set_shader_parameter(value, values[value])
	return material


## Each cell has its grass twice: near, and simpler farther. Only one of the two is drawn.
func _sow() -> void:
	var numbers := FileAccess.get_file_as_bytes(HERE + "herbe.bin").to_float32_array()
	var cells := {}
	for i in range(0, numbers.size(), PER_CLUMP):
		var key := Vector3i(floori(numbers[i] / CELL_M), floori(numbers[i + 2] / CELL_M), int(numbers[i + 5]))
		if key not in cells:
			cells[key] = PackedInt32Array()
		cells[key].append(i)
	var values := _get_lights()
	values.merge({"baked_ground": _ground, "foot": FOOT, "fresh": FRESH, "dry": DRY, "seen_m": SEEN_M})
	var material := _make_material("herbe", values)
	var looks := [[_make_clump(5, true, false), _make_clump(4, false, false)], [_make_clump(3, true, true), _make_clump(3, false, true)]]
	for key: Vector3i in cells:
		var middle := Vector3((key.x + 0.5) * CELL_M, 0.0, (key.y + 0.5) * CELL_M)
		for i: int in cells[key]:
			middle.y += numbers[i + 1] / cells[key].size()
		var places: Array[Transform3D] = []
		for i: int in cells[key]:
			var high := numbers[i + 4]
			var wide := minf(0.45 + 0.6 * high, 0.8)
			var shape := Basis(Vector3.UP, deg_to_rad(numbers[i + 3])) * Basis.from_scale(Vector3(wide, high, wide))
			places.append(Transform3D(shape, Vector3(numbers[i], numbers[i + 1], numbers[i + 2]) - middle))
		for is_far in 2:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = looks[key.z][is_far]
			many.instance_count = places.size()
			for i in places.size():
				many.set_instance_transform(i, places[i])
			many.visible_instance_count = roundi(places.size() * density)
			var look := MultiMeshInstance3D.new()
			look.name = "Herbe"
			look.multimesh = many
			look.material_override = material
			look.position = middle
			look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			look.visibility_range_begin = NEAR_M * is_far
			look.visibility_range_end = SEEN_M + CELL_M * 0.5 if is_far else NEAR_M
			add_child(look, true)


## Wide pointed leaves round a point, 1 m high. In two triangles they are curved, in one they are straight and wider.
func _make_clump(blades: int, is_curved: bool, has_flowers: bool) -> ArrayMesh:
	var chance := RandomNumberGenerator.new()
	chance.seed = 5
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	for i in blades:
		var turn := TAU * (i + chance.randf_range(-0.3, 0.3)) / blades
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var high := chance.randf_range(0.62, 1.0)
		var lean := chance.randf_range(0.16, 0.46)
		var foot := out * chance.randf_range(0.03, 0.2)
		var side := Vector3(-out.z, 0.0, out.x).rotated(Vector3.UP, chance.randf_range(-0.9, 0.9)) * (0.095 if is_curved else 0.125)
		var tip := foot + out * lean + Vector3.UP * high
		var luck := chance.randf()
		var dark := Color(0.0, luck, 0.0)
		points.append_array([foot - side, foot + side])
		colours.append_array([dark, dark])
		if is_curved:
			var elbow := foot + out * lean * 0.28 + Vector3.UP * high * 0.55 + side * 1.05
			points.append_array([elbow, foot - side, elbow])
			colours.append_array([Color(0.55, luck, 0.0), dark, Color(0.55, luck, 0.0)])
		points.append(tip)
		colours.append(Color(high, luck, 0.0))
		if has_flowers and i < 3:
			_add_flower(points, colours, tip + Vector3.UP * 0.02, luck, 5 if is_curved else 2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_flower(points: PackedVector3Array, colours: PackedColorArray, at: Vector3, luck: float, petals: int) -> void:
	for k in petals:
		var a := TAU * k / petals
		var b := a + TAU / petals * 0.62
		points.append_array([at, at + Vector3(cos(a), 0.30, sin(a)) * 0.17, at + Vector3(cos(b), 0.30, sin(b)) * 0.17])
		colours.append_array([Color(1.0, luck, 0.5), Color(1.0, luck, 1.0), Color(1.0, luck, 1.0)])


## Beside the path, never over it: [x, y of the lawn, z, metres round it].
func _add_butterflies() -> void:
	var homes := [[-9.0, -0.4, 2.0], [-8.5, -0.4, -9.0], [9.0, -0.4, -6.0], [-7.5, -0.5, -22.0], [10.5, -0.4, -12.0], [-6.5, -0.4, -28.0], [13.0, -0.5, -33.0], [30.5, -0.5, -20.0], [32.5, -0.5, -30.0], [15.0, -0.5, -42.0], [32.5, -0.5, -44.0]]
	var wings := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	for side: float in [-1.0, 1.0]:
		points.append_array([Vector3(0, 0, 0.10), Vector3(side * 0.24, 0, 0.16), Vector3(side * 0.13, 0, -0.02), Vector3(0, 0, 0.04), Vector3(side * 0.17, 0, -0.02), Vector3(side * 0.08, 0, -0.17)])
		colours.append_array([Color.BLACK, Color.WHITE, Color.WHITE, Color.BLACK, Color.WHITE, Color.WHITE])
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colours
	wings.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = wings
	many.instance_count = homes.size()
	for i in homes.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(homes[i][0], homes[i][1], homes[i][2])))
		many.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 1.25, 1.1, 0.0))
	var look := MultiMeshInstance3D.new()
	look.name = "Papillons"
	look.multimesh = many
	look.material_override = _make_material("papillons", {})
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.extra_cull_margin = 3.0
	add_child(look, true)


## The ground of the trial of M060, with the new picture. On the lawn the gust passes as a paler wave; on the path nothing moves.
func _get_baked(old: ShaderMaterial) -> ShaderMaterial:
	if old in _materials:
		return _materials[old]
	var is_lawn := old.shader.resource_path.get_file() == "ile.gdshader"
	var matter := old.resource_path.get_file().get_basename()
	var material := super(old)
	if matter == "herbe" or is_lawn:
		material.set_shader_parameter("picture", _open("herbe.webp", true))
		material.set_shader_parameter("picture_m", 5.0)
	var code := material.shader.code
	if is_lawn:
		code = code.replace("render_mode specular_disabled;", "render_mode specular_disabled;\n#include \"%svent.gdshaderinc\"" % HERE)
		code = code.replace("* tint;\n\t} else if (UV.y < 1.5)", "* tint;\n\t\tcolour = mix(colour, colour * vec3(1.55, 1.32, 1.1), get_gust(place.xz, TIME) * 0.55);\n\t} else if (UV.y < 1.5)")
	elif matter in ["quartz", "granit"]:
		code = code.replace("read_baked(place, facing.y > 0.5 ? vec3(0.0) : normalize(facing))", "(facing.y > 0.5 ? vec3(1.0, 1.0, 0.0) : read_baked(place, normalize(facing)))")  # no pixel for the top of a wall
	material.shader.code = code
	return material
