# Version C: the things of version B, their light read from the pictures made by espace/artiste/cuisson/cuire.py. Only the ball draws a shadow.
extends "res://vitrines/cuisson/ile_fournie.gd"

const FOLDER := "res://vitrines/cuisson/"
const SUN := Vector3(1.0, 0.888, 0.673) * 0.52  # soleil.tscn, in linear light
const SKY := Vector3(0.448, 0.638, 1.0) * 0.42  # ambiance.tres
const WARMTH := Vector3(0.319, 0.163, 0.064)  # objets.tres
const ROW := 1024
## Added to the shaders of the ground: the baked sun, sky and light sent back, instead of the live shadows. Its drawing does not change.
const GROUND_CODE := """
uniform sampler2D baked_ground : filter_linear, repeat_disable;
uniform vec4 baked_zone;
uniform vec3 baked_back;
varying float baked_sun;

vec3 read_baked(vec3 at, vec3 way) {
	vec2 spot = (at.xz + way.xz * 0.3 - baked_zone.xy) / baked_zone.zw;
	if (spot != clamp(spot, 0.0, 1.0)) {
		return vec3(1.0, 1.0, 0.0);
	}
	vec3 baked = texture(baked_ground, spot).rgb;
	return baked * baked;
}

void light() {
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * baked_sun * LIGHT_COLOR / PI;
}

void fragment() {"""
const GROUND_END := """
	vec3 baked = %s;
	baked_sun = baked.r;
	AO = baked.g;
	EMISSION = ALBEDO * baked_back * baked.b;
}"""

var _light: Dictionary
var _ground: Texture2D
var _points: Texture2D
var _feet: Texture2D
var _materials := {}  # material of the ground -> the same, baked
var _shown := {}  # low or not -> material


func _ready() -> void:
	_light = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "lumiere.json"))
	_ground = ImageTexture.create_from_image(Image.load_from_file(FOLDER + "sol.webp"))
	_points = ImageTexture.create_from_image(Image.load_from_file(FOLDER + "objets.webp"))
	_feet = ImageTexture.create_from_image(Image.load_from_file(FOLDER + "pieds.webp"))
	var zone := Rect2(_light.zone[0], _light.zone[1], _light.zone[2], _light.zone[3])
	var inside := {}
	var outside := {}
	var i := 0
	for thing: Array in JSON.parse_string(FileAccess.get_file_as_string(FULLER)).objets:
		if not zone.has_point(Vector2(thing[1][0], thing[1][2])):
			_add_to(outside, thing)
			continue
		var key := [thing[0], floori(thing[1][2] / PIECE_M)]
		if key not in inside:
			inside[key] = {"places": [], "bases": []}
		inside[key].places.append(get_place(thing))
		inside[key].bases.append(int(_light.bases[i]))
		i += 1
	for key: Array in outside:
		_add_all(key[0], outside[key])
	for key: Array in inside:
		_add_all(key[0], inside[key].places)
		_give_light(get_child(-1), inside[key].bases)


func _give_light(look: MultiMeshInstance3D, bases: Array) -> void:
	var is_low: bool = bases[0] < 0
	var old := look.multimesh
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = old.mesh
	many.instance_count = old.instance_count
	for i in bases.size():
		many.set_instance_transform(i, old.get_instance_transform(i))
		many.set_instance_custom_data(i, Color(maxi(bases[i], 0) % ROW, maxi(bases[i], 0) / ROW, 0.0, 0.0))
	look.multimesh = many
	look.material_override = _get_material(is_low)


func _get_material(is_low: bool) -> ShaderMaterial:
	if is_low not in _shown:
		var sun: DirectionalLight3D = load("res://art/soleil.tscn").instantiate()
		var material := ShaderMaterial.new()
		material.shader = load(FOLDER + "objets_cuits.gdshader")
		var values := {"picture": load("res://art/objets/couleurs.png"), "lights": _points, "feet": _feet, "zone": _get_zone(), "sun_way": sun.basis.z,
			"sun": SUN, "sky": SKY, "back": _get_back("objets"), "warmth": WARMTH, "is_low": is_low}
		for value: String in values:
			material.set_shader_parameter(value, values[value])
		sun.free()
		_shown[is_low] = material
	return _shown[is_low]


func _get_zone() -> Vector4:
	return Vector4(_light.zone[0], _light.zone[1], _light.zone[2], _light.zone[3])


func _get_back(of: String) -> Vector3:
	return Vector3(_light.tint[of][0], _light.tint[of][1], _light.tint[of][2])


## The path and the lawn take the baked light; nothing of the level draws a shadow any more.
func bake_ground(level: Node3D) -> void:
	for part: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var picture := part as MeshInstance3D
		if not picture or not picture.mesh:
			continue
		for i in picture.mesh.get_surface_count():
			var old := picture.get_active_material(i) as ShaderMaterial
			if old and old.shader.resource_path.get_file() in ["sol.gdshader", "ile.gdshader"]:
				picture.set_surface_override_material(i, _get_baked(old))


func _get_baked(old: ShaderMaterial) -> ShaderMaterial:
	if old not in _materials:
		var is_lawn := old.shader.resource_path.get_file() == "ile.gdshader"
		# Holes, cliffs and rocks keep their light of today: they are seen by their own dark.
		var reading := "UV.y < 0.5 || (UV.y > 1.5 && UV.y < 2.5) ? read_baked(place, vec3(0.0)) : vec3(1.0, 1.0, 0.0)" if is_lawn else "read_baked(place, facing.y > 0.5 ? vec3(0.0) : normalize(facing))"
		var code := old.shader.code.strip_edges().replace("void fragment() {", GROUND_CODE)
		var shader := Shader.new()
		shader.code = code.left(-1) + GROUND_END % reading
		var material: ShaderMaterial = old.duplicate()
		material.shader = shader
		material.set_shader_parameter("baked_ground", _ground)
		material.set_shader_parameter("baked_zone", _get_zone())
		material.set_shader_parameter("baked_back", _get_back("sol"))
		_materials[old] = material
	return _materials[old]
