# The living island: ground baked by Cycles, the shadow of the ball worked out by the ground itself, full of plants and of grass that moves in the wind.
# Everything that moves does so in a shader, and nothing here touches the ball. Its files are written by espace/artiste/vivant.py.
# For whoever shows it: docs/artiste/ile.md, « L'île vivante dans le jeu ».
extends "res://art/ile.gd"

## The one number for a slower phone: 1 all the grass, 0.5 every second clump, 0 none. Read once, when the island enters the tree.
@export_range(0.0, 1.0) var density := 1.0

const HERE := "res://art/ile_vivante/"
const GRASS_M := 5.0  # side of herbe.webp
const NEAR_M := 12.0  # from the camera to the middle of a cell of grass: farther, each blade is one triangle instead of two
const SEEN_M := 44.0
const CELL_M := 8.0
const FLOWER_CELL_M := 16.0  # as in vivant.py
const PER_CLUMP := 12  # numbers of a MultiMesh
const SIMPLER := 0.2  # DETAIL of the island of today is 0.27: the triangles saved here pay for the grass
## Three models in one file, near, middle and far, written by vivant.py loin: Godot takes one by the distance written in it, SIMPLER does not count.
const THREE_LEVELS := ["chene", "chene_large", "sapin", "sapin_touffu", "buisson", "fleurs", "fougere"]
const FEW := ["ruine_mur", "ruine_colonne", "cloture", "cloture_cassee", "tronc_couche", "souche_creuse", "rocher_mousse", "chene_large", "sapin_touffu", "rocher"]
const FEW_PIECE_M := 1000.0  # fewer drawings for what is rare
const LOW_CELL_M := 48.0  # the low things are drawn by squares, and not at all from so far:
const LOW_SEEN := {"fougere": 95.0, "fleurs": 95.0, "pierres": 95.0, "buisson": 130.0}  # to the middle of a square: 34 m less for its nearest corner (M084)
const SIGN_SIZE := 1.15  # larger flowers show the way: seen from everywhere
const FOOT := Color(0.275, 0.48, 0.21)  # the lawn as it is on the screen, before the light
const FRESH := Color(0.41, 0.69, 0.19)
const DRY := Color(0.54, 0.72, 0.22)
const SUN := Vector3(1.0, 0.888, 0.673) * 0.52  # soleil.tscn, in linear light
const SKY := Vector3(0.448, 0.638, 1.0) * 0.42  # ambiance.tres
const WARMTH := Vector3(0.319, 0.163, 0.064)  # objets.tres
## file -> [metres at the top, from this height, top]: what moves, and how much
const SWAYS := {"sapin": [0.16, 0.9, 5.0], "sapin_touffu": [0.16, 0.9, 5.5], "chene": [0.20, 1.6, 4.5], "chene_large": [0.20, 1.6, 5.0],
	"buisson": [0.10, 0.1, 1.3], "fougere": [0.16, 0.05, 0.8], "fleurs": [0.13, 0.1, 1.3]}
const SHADED := ["fougere", "fleurs", "pierres"]
## Added to the shaders of the ground, which leave the light of the game: the baked sun, sky and light sent back, the shadow of the ball and of
## the finish. Its drawing does not change. shine: what the sky adds to a dull surface, which Godot adds too.
const GROUND_CODE := """
#include "res://art/ile_vivante/lumiere.gdshaderinc"
uniform sampler2D baked_ground : filter_linear, repeat_disable;
uniform vec4 baked_zone;
uniform vec3 baked_back;
uniform vec3 shine;

vec3 read_baked(vec3 at, vec3 way) {
	vec2 spot = (at.xz + way.xz * 0.3 - baked_zone.xy) / baked_zone.zw;
	if (spot != clamp(spot, 0.0, 1.0)) {
		return vec3(1.0, 1.0, 0.0);
	}
	vec3 baked = texture(baked_ground, spot).rgb;
	return baked * baked;
}

void fragment() {"""
## Added to the lawn. The sown grass stops at SEEN_M: farther, its clumps and its flowers are drawn on the ground, or the hills are bare.
const MEADOW_CODE := """
		float away = distance(place.xz, CAMERA_POSITION_WORLD.xz);
		float far = smoothstep(22.0, 40.0, away);
		vec3 clumps = texture(picture, place.zx / 31.0).rgb * tint;
		float patch_ = 0.5 + 0.5 * sin(place.x * 0.31 + 2.0 * sin(place.z * 0.17)) * sin(place.z * 0.27 + 1.3);
		colour = mix(colour, clumps * mix(vec3(0.95, 1.0, 0.9), vec3(1.75, 1.42, 1.0), smoothstep(0.3, 0.75, patch_)), far * 0.85);
		vec2 cell = floor(place.xz / 1.1);
		vec3 luck = fract(sin(vec3(dot(cell, vec2(12.99, 78.23)), dot(cell, vec2(39.35, 11.13)), dot(cell, vec2(73.16, 52.24)))) * 43758.5);
		float bed = sin(place.x * 0.23 + 1.7) * sin(place.z * 0.19 + 0.6) + 0.35 * sin(place.x * 0.71 - place.z * 0.53);
		float dot_ = 1.0 - smoothstep(0.16, 0.24, distance(fract(place.xz / 1.1), 0.25 + 0.5 * luck.xy));
		vec3 petal = luck.z < 0.55 ? vec3(0.97, 0.95, 0.90) : (luck.z < 0.8 ? vec3(0.72, 0.56, 0.90) : vec3(0.97, 0.82, 0.35));
		colour = mix(colour, petal, dot_ * step(0.45, bed) * far * (1.0 - smoothstep(75.0, 120.0, away)));
		colour = mix(colour, colour * vec3(1.55, 1.32, 1.1), get_gust(place.xz, TIME) * 0.55);
"""
## Added to earth and sand: the grass before and after runs over them, with an uneven end. chemin.res says how far it is.
const FRINGE_CODE := """
	float from_grass = min(UV.x, UV.y);
	vec3 fringe_ = texture(fringe, vec2((UV2.x + (UV.x < UV.y ? 0.0 : 1.7)) / 4.0, min(from_grass, 1.0) * 0.5)).rgb;
	vec3 lawn = texture(grass, at / grass_m).rgb;
	float mown = smoothstep(-0.05, 0.05, sin(at.y * PI / grass_stripe_m)) - 0.5;
	lawn *= (1.0 + grass_stripe_strength * mown) * mix(1.0, 0.5 + fringe_.g, smoothstep(0.0, 0.15, from_grass));
	float broad = sin(at.x * 0.83 + 1.3 * sin(at.y * 0.61)) * sin(at.y * 0.97 + 0.9 * sin(at.x * 0.47));
	colour *= 1.0 + 0.045 * broad;  // wider than the picture: it is not seen to repeat
	if (is_top && facing.y > 0.0 && from_grass < 1.0) {
		colour = mix(colour * (1.0 - 0.38 * fringe_.b), lawn, fringe_.r);
	}
	ALBEDO = colour;"""
const FRINGE_VALUES := """
uniform sampler2D grass : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fringe : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float grass_m = 5.0;
uniform float grass_stripe_m = 2.0;
uniform float grass_stripe_strength = 0.17;
"""
const GROUND_END := """
	vec3 baked = %s;
	vec3 own = to_light(ALBEDO);
	vec3 calm = (own * sky + shine) * baked.g + to_light(ALBEDO * baked_back * baked.b);
	ALBEDO = add_sun(calm, own * sun * max(dot(%s, sun_way), 0.0) * baked.r * get_sun(place + 0.015 * %s, -VERTEX.z));
}"""
## Added to the water: no baked light, but the same sun. Its surface is flat.
const WATER_END := """
	vec3 spot = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 own = to_light(ALBEDO);
	ALBEDO = add_sun(own * sky + shine, own * sun * sun_way.y * get_sun(spot, -VERTEX.z));
}"""
const SKY_SHINE := Vector3(0.0004, 0.0055, 0.0148)  # measured in the dark of the holes
## Added to what keeps the light of the game: the ball and the finish.
const SUNLIT_CODE := """
#include "res://art/ile_vivante/au_soleil.gdshaderinc"

void fragment() {"""
const SUNLIT_END := """
	mirror = 0.16 * SPECULAR * SPECULAR;
	glow = to_light(EMISSION);
	sunny = get_sun((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, -VERTEX.z);
}"""

var _light: Dictionary
var _ground: Texture2D
var _feet: Texture2D
var _grass: Texture2D
var _fringe: Texture2D
var _colours: Texture2D
var _materials := {}  # material of the ground -> the same, baked
var _seen_materials := {}
var _sunlit := {}  # file of a shader -> the same, with the difference of the sun
var _light_values: Dictionary
var _level: Node3D
var _game: Node  # the one that plays the level now: the level outlives it
var _ball: Node3D
var _flag: Node3D
var _flag_m := INF
var _under_ball: Array[ShaderMaterial]  # what must know where the ball is
var _under_mast: Array[ShaderMaterial]
var _dressed: Array  # what has another look on the screen than its own


func _ready() -> void:
	process_priority = 1  # after the flag: it falls up to 30 cm in one picture, and its shadow with it
	_light = _read("lumiere.json")
	_light_values = _get_lights()
	_ground = _open("lumiere_sol.webp")
	_feet = _open("lumiere_pieds.webp")
	_grass = _open("herbe.webp", true)
	_fringe = _open("bord.webp", true)
	_colours = _open("couleurs.png")
	var groups := {}  # [file, piece x, piece z] -> where
	for thing: Array in _read("decor.json").objets:
		var is_low: bool = thing[0].get_file() in LOW_SEEN and not (thing[0].get_file() == "fleurs" and thing[3] > SIGN_SIZE)
		var key := [thing[0], floori(thing[1][0] / LOW_CELL_M), floori(thing[1][2] / LOW_CELL_M)] if is_low else [thing[0], null, floori(thing[1][2] / (FEW_PIECE_M if thing[0].get_file() in FEW else PIECE_M))]
		if key not in groups:
			groups[key] = []
		groups[key].append(get_place(thing))
	for key: Array in groups:
		_add_all(key[0], groups[key])
		var look: MultiMeshInstance3D = get_child(-1)
		look.material_override = _get_seen(key[0].get_file())
		look.lod_bias = SIMPLER
		if key[0].get_file() in THREE_LEVELS:
			look.multimesh.mesh = load(HERE + key[0].get_file() + ".res")
			look.lod_bias = 1.0
		look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		look.visibility_range_end = 0.0 if key[1] == null else LOW_SEEN[key[0].get_file()]
	_sow()
	_add_butterflies()


## After the game has moved everything, and before the picture is drawn.
func _process(_delta: float) -> void:
	if not _level:
		return
	if _level.get_parent() != _game:
		_enter_game(_level.get_parent())
	if _ball:
		var place := _ball.get_global_transform_interpolated().origin
		for material in _under_ball:
			material.set_shader_parameter("ball", Vector4(place.x, place.y, place.z, Level.BALL_RADIUS_M))
	if _flag and _flag.position.y != _flag_m:
		_flag_m = _flag.position.y
		for material in _under_mast:
			material.set_shader_parameter("flag_m", _flag_m)


## The sun loses its shadow, for this game only: the ground draws those of the ball and of the finish itself.
func _enter_game(game: Node) -> void:
	_game = game
	_ball = game.get_node_or_null("Bille/Dessin")
	_flag = null
	_flag_m = INF
	_under_ball.assign(_materials.values())
	_under_mast.assign(_materials.values())
	var sun: DirectionalLight3D = game.get_node_or_null("Soleil")
	if not _ball or not sun:  # not the game: a test, a picture of the island
		_ball = null
		return
	sun.shadow_enabled = false
	_under_mast.append(_keep_look(_ball, true))
	var finish: Node3D
	for part in game.get_children():
		if part.has_method("celebrate"):
			finish = part
	if finish:
		_flag = finish.get_node("Modele/Drapeau")
		var pole := _keep_look(finish.get_node("Modele/Mat"))
		_under_ball.append(pole)
		_under_mast.append(pole)
		_keep_look(_flag)
		_keep_look(finish.get_node("Confettis"))
	for material in _under_mast:
		var foot := finish.global_position if finish else Vector3.ZERO
		var turn := finish.global_rotation.y if finish else 0.0
		material.set_shader_parameter("mast", Vector4(foot.x, foot.y, foot.z, 1.0 if finish else 0.0))
		material.set_shader_parameter("mast_turn", Vector2(cos(turn), sin(turn)))


## Without its shadow the sun of Godot is a little darker: what stays in its light gets the difference back.
func _keep_look(part: GeometryInstance3D, is_shared := false) -> ShaderMaterial:
	var old := part.material_override if part.material_override else (part as MeshInstance3D).get_active_material(0)
	var material := old as ShaderMaterial
	if not material:
		material = ShaderMaterial.new()
		material.shader = preload("res://art/ile_vivante/mat.gdshader")
		material.set_shader_parameter("picture", (old as BaseMaterial3D).albedo_texture)
		material.set_shader_parameter("is_standard", true)
	elif is_shared:
		material = material.duplicate()
	var file := material.shader.resource_path
	if file not in _sunlit:
		_sunlit[file] = Shader.new()
		_sunlit[file].code = material.shader.code.strip_edges().replace("void fragment() {", SUNLIT_CODE).left(-1) + SUNLIT_END
	material.shader = _sunlit[file]
	material.set_shader_parameter("sun_way", _light_values.sun_way)
	material.set_shader_parameter("sky", SKY)
	if material != old:  # on the screen only: the part still tells its own look
		RenderingServer.instance_geometry_set_material_override(part.get_instance(), material.get_rid())
		_dressed.append(part)
	return material


## The parts of the game get their own look back before these ones are thrown away, or Godot complains.
func _exit_tree() -> void:
	for part: Variant in _dressed:
		if is_instance_valid(part):
			RenderingServer.instance_geometry_set_material_override(part.get_instance(), RID())
	_dressed.clear()
	_game = null
	_ball = null
	_flag = null


func _read(file: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(HERE + file))


## Read as plain bytes: these pictures are not imported ("keep"), so an export holds them as they are.
func _open(file: String, is_tiled := false) -> Texture2D:
	var bytes := FileAccess.get_file_as_bytes(HERE + file)
	var picture := Image.new()
	if file.ends_with(".png"):
		picture.load_png_from_buffer(bytes)
	else:
		picture.load_webp_from_buffer(bytes)
	if is_tiled:
		picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


func _get_seen(file: String) -> ShaderMaterial:
	if file not in _seen_materials:
		var values := _light_values.duplicate()
		values.merge({"picture": _colours, "feet": _feet, "warmth": WARMTH, "is_low": file in SHADED})
		if file in SWAYS:
			values.merge({"sway_m": SWAYS[file][0], "from_m": SWAYS[file][1], "top_m": SWAYS[file][2]})
		_seen_materials[file] = _make_material("objets", values)
	return _seen_materials[file]


func _get_lights() -> Dictionary:
	var sun: DirectionalLight3D = load("res://art/soleil.tscn").instantiate()
	var way := sun.basis.z
	sun.free()
	return {"zone": _get_zone(), "sun_way": way, "sun": SUN, "sky": SKY, "back": _get_back("sol")}


func _get_zone() -> Vector4:
	return Vector4(_light.zone[0], _light.zone[1], _light.zone[2], _light.zone[3])


func _get_back(of: String) -> Vector3:
	return Vector3(_light.tint[of][0], _light.tint[of][1], _light.tint[of][2])


func _make_material(shader: String, values: Dictionary) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(HERE + shader + ".gdshader")
	for value: String in values:
		material.set_shader_parameter(value, values[value])
	return material


## Each cell has its grass twice: near, and simpler farther. Only one of the two is drawn.
## herbe.bin is already what a MultiMesh takes: number of cells, [x, y, z, flower or not, clumps] of each, then the clumps.
func _sow() -> void:
	var numbers := FileAccess.get_file_as_bytes(HERE + "herbe.bin").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).to_float32_array()
	var values := _light_values.duplicate()
	values.merge({"baked_ground": _ground, "foot": FOOT, "fresh": FRESH, "dry": DRY, "seen_m": SEEN_M})
	var material := _make_material("herbe", values)
	var looks := [[_make_clump(5, true, false), _make_clump(4, false, false)], [_make_clump(3, true, true), _make_clump(3, false, true)]]
	var from := 1 + int(numbers[0]) * 5
	for cell in int(numbers[0]):
		var head := numbers.slice(1 + cell * 5, 6 + cell * 5)
		var count := int(head[4])
		var clumps := numbers.slice(from, from + count * PER_CLUMP)
		from += count * PER_CLUMP
		var wider := (FLOWER_CELL_M - CELL_M) * 0.5 * head[3]
		var box := AABB()
		for is_far in 2:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = looks[int(head[3])][is_far]
			many.instance_count = count
			many.buffer = clumps
			many.visible_instance_count = roundi(count * density)
			var look := MultiMeshInstance3D.new()
			look.name = "Herbe"
			look.multimesh = many
			look.material_override = material
			look.position = Vector3(head[0], head[1], head[2])
			look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not is_far:
				box = many.get_aabb()
			look.custom_aabb = box  # Godot measures the distance to the middle of the box: with two boxes, a cell could be in neither range
			look.visibility_range_begin = (NEAR_M + wider) * is_far
			look.visibility_range_end = SEEN_M + CELL_M * 0.5 + wider if is_far else NEAR_M + wider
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


## Beside the path, never over it: a place every 14 m or so, on the lawn.
func _add_butterflies() -> void:
	var homes: Array = _read("papillons.json")
	var wings := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	for side: float in [-1.0, 1.0]:
		points.append_array([Vector3(0, 0, 0.14), Vector3(side * 0.34, 0, 0.23), Vector3(side * 0.18, 0, -0.03), Vector3(0, 0, 0.05), Vector3(side * 0.24, 0, -0.03), Vector3(side * 0.11, 0, -0.24)])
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
		many.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 1.5, 1.2, 0.0))
	var look := MultiMeshInstance3D.new()
	look.name = "Papillons"
	look.multimesh = many
	look.material_override = _make_material("papillons", {})
	look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.extra_cull_margin = 3.0
	add_child(look, true)


## The path takes its lighter picture (espace/artiste/vivant/chemin.gd). The old one stays, hidden: the ball reads there what it rolls on.
## Once, after the level has entered the tree: it looks for its lawn there, by the material that changes here. Nothing of the level casts a shadow any more.
func bake_ground(level: Node3D) -> void:
	_level = level
	var road := level.find_child("Chemin", true, false)
	var old: MeshInstance3D = road.find_child("Dessin", true, false) if road else null  # none in some tests
	if old:
		var path := MeshInstance3D.new()
		path.name = "Chemin"
		path.mesh = load(HERE + "chemin.res")
		for surface in path.mesh.get_surface_count():
			path.set_surface_override_material(surface, old.get_active_material(surface))
		add_child(path, true)
		old.hide()
	for part: GeometryInstance3D in level.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var picture := part as MeshInstance3D
		if picture == old or not picture or not picture.mesh:
			continue
		for i in picture.mesh.get_surface_count():
			var material := picture.get_active_material(i) as ShaderMaterial
			if material and material.shader.resource_path.get_file() in ["sol.gdshader", "ile.gdshader", "eau.gdshader"]:
				picture.set_surface_override_material(i, _get_baked(material))


## The same drawing, in the baked light. On the lawn the gust passes as a paler wave; on the path nothing moves but the tufts.
func _get_baked(old: ShaderMaterial) -> ShaderMaterial:
	if old in _materials:
		return _materials[old]
	var is_lawn := old.shader.resource_path.get_file() == "ile.gdshader"
	var is_water := old.shader.resource_path.get_file() == "eau.gdshader"
	var matter := old.resource_path.get_file().get_basename()
	var facing := "way" if is_lawn else "normalize(facing)"
	var reading := "read_baked(place, facing.y > 0.5 ? vec3(0.0) : normalize(facing))"
	if is_lawn:  # never black under the trees; holes, cliffs and rocks keep their light of today: they are seen by their own dark
		reading = "UV.y < 0.5 || (UV.y > 1.5 && UV.y < 2.5) ? mix(vec3(0.0, 0.45, 0.0), vec3(1.0), read_baked(place, vec3(0.0))) : vec3(1.0, 1.0, 0.0)"
	elif matter in ["quartz", "granit"]:  # a wall is seen from far: always in the sun, never as dark as the hole or the corner it stands in
		reading = "(facing.y > 0.5 ? vec3(1.0, 1.0, 0.0) : mix(vec3(1.0, 1.0, 0.0), read_baked(place, normalize(facing)), vec3(0.0, 0.35, 1.0)))"
	var code := old.shader.code.strip_edges().replace("void fragment() {", GROUND_CODE).left(-1) + (WATER_END if is_water else GROUND_END % [reading, facing, facing])
	code = code.replace("render_mode specular_schlick_ggx;", "render_mode unshaded;").replace("render_mode specular_disabled;", "render_mode unshaded;")
	var is_loose := matter in ["bois", "plastique"]
	if is_loose:
		code = code.replace("\tALBEDO = colour;", FRINGE_CODE.trim_prefix("\n")).replace("varying vec3 place;", FRINGE_VALUES + "varying vec3 place;")
	if is_lawn:
		code = code.replace("* tint;\n\t} else if (UV.y < 1.5)", "* tint;\n" + MEADOW_CODE + "\t} else if (UV.y < 1.5)")
	var material: ShaderMaterial = old.duplicate()
	material.shader = Shader.new()
	material.shader.code = code
	var values := {"baked_ground": _ground, "baked_zone": _get_zone(), "baked_back": _get_back("sol"),
		"sun_way": _light_values.sun_way, "sun": SUN, "sky": SKY, "shine": SKY_SHINE if is_lawn or is_water else Vector3.ZERO}
	if is_lawn or matter == "herbe":
		values.merge({"picture": _grass, "picture_m": GRASS_M})
	if is_loose:
		var mown: ShaderMaterial = load("res://art/matieres/herbe.tres")
		values.merge({"grass": _grass, "fringe": _fringe, "grass_m": GRASS_M, "grass_stripe_m": mown.get_shader_parameter("stripe_m"), "grass_stripe_strength": mown.get_shader_parameter("stripe_strength")})
	for value: String in values:
		material.set_shader_parameter(value, values[value])
	_materials[old] = material
	return material
