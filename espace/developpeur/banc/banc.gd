# Tells what costs time on a phone: plays ten seconds of a real play again and again, each time without one thing, and shows the times of the pictures.
# Never in the published game: espace/developpeur/banc.py puts it in a copy, with mesure.js and trajet.json. How to read it: docs/developpeur/banc.md.
extends Node

const LEVEL := "res://niveaux/tutoriel.json"
const FONT := preload("res://interface/vegur_gras.otf")
## The last one is the first one again: if it is slower, the phone got hot and the others are to be read with care.
const TRIALS := [
	["Tout", []],
	["Sans ombre ni second passage", ["shadow"]],
	["Mer unie", ["sea"]],
	["Ciel uni", ["sky"]],
	["Sans herbe", ["grass"]],
	["Sans objets", ["objects"]],
	["Sans lissage", ["smooth"]],
	["Résolution 0,75", ["scale"]],
	["Presque rien", ["shadow", "sea", "sky", "grass", "objects", "smooth", "scale"]],
	["Tout, encore", []],
]
const WARM_UP_S := 0.6  # for each trial: what the phone prepares once must not count
const SETTLE_S := 1.5  # at the beginning of each trial, not counted
const COUNTED_S := 8.5
const SMALLER := 0.75
const PLAIN_SKY := Color(0.36, 0.67, 0.93)
## Without a clock on the graphics card, the picture is drawn 2, 4, 8 or 16 times, until it takes longer than two turns of a slow screen.
const HEAVY_MS := 34.0
const MOST_DRAWS := 16
const HEAVY_STEP_S := 0.25

var _game: Node3D
var _camera := Camera3D.new()
var _ball: MeshInstance3D
var _poses: Array  # t, ball x y z, camera x y z, camera quaternion x y z w
var _from_s := 0.0  # where the counted part begins
var _clock_s := 0.0  # on the recorded play
var _last_usec := 0
var _draws := 1
var _fingers := {}
var _was_held := true  # during the whole trial
var _picture_count := 0
var _triangles := 0.0
var _calls := 0.0

var _sun: DirectionalLight3D
var _has_shadow: bool
var _world: WorldEnvironment
var _sky: Environment
var _plain_sky: Environment
var _waters := {}  # node: [its material, the plain one]
var _grass: Array[Node]
var _objects: Array[Node]
var _smooth: Viewport.MSAA

var _words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://textes/textes.json"))
var _screen := CanvasLayer.new()
var _phrase: Label


func _ready() -> void:
	process_priority = 1000  # after the game has placed everything
	_screen.layer = 100
	add_child(_screen)
	_phrase = _write(_words.bench_hold, 24)
	_phrase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_phrase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phrase.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 24)
	_phrase.offset_top = 90
	_screen.add_child(_phrase)
	await get_tree().create_timer(0.2).timeout  # the phrase is on the screen while the level opens
	var play: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://trajet.json"))
	_poses = play.poses
	_from_s = play.from_s
	_open_game()
	JavaScriptBridge.eval(FileAccess.get_file_as_string("res://mesure.js"), true)
	while not _ask("bench.mark()"):
		await get_tree().process_frame
	_tell("ready")
	while _fingers.is_empty():
		await get_tree().process_frame
	_show_results(await _run())


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = true
		else:
			_fingers.erase(event.index)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	_clock_s += (now - _last_usec) / 1e6
	_last_usec = now
	if not _game:
		return
	_was_held = _was_held and not _fingers.is_empty()
	_picture_count += 1
	_triangles += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)  # of one drawing, the last
	_calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_place()
	for i in _draws - 1:
		RenderingServer.force_draw(false)


## The whole game runs, its ball waiting at the start: only its drawing and the view follow the recorded play. The finger reaches nothing in it.
func _open_game() -> void:
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = LEVEL
	add_child(_game)
	for node: Node in [Journal] + _game.find_children("*", "", true, false):
		node.set_process_input(false)
		node.set_process_unhandled_input(false)
	Journal.set_process(false)  # no trace and no « images »: this is not a play
	_ball = _game.get_node("Bille/Dessin")
	_ball.top_level = true
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	add_child(_camera)
	for node: Node3D in [_ball, _camera]:
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.make_current()

	_sun = _game.get_node("Soleil")
	_has_shadow = _sun.shadow_enabled
	_world = _game.get_node("Monde")
	_sky = _world.environment
	_plain_sky = _sky.duplicate()
	_plain_sky.background_mode = Environment.BG_COLOR
	_plain_sky.background_color = PLAIN_SKY
	_smooth = get_window().msaa_3d
	for water: MeshInstance3D in _game.find_children("Mer", "MeshInstance3D", true, false) + _game.find_children("Lac", "MeshInstance3D", true, false):
		var plain := StandardMaterial3D.new()
		plain.albedo_color = Color(0.13, 0.47, 0.68)
		plain.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_waters[water] = [water.material_override, plain]
	for node in _game.get_node("Terrain").find_children("*", "MultiMeshInstance3D", true, false):
		(_grass if node.name.begins_with("Herbe") else _objects).append(node)
	assert(_waters.size() == 2 and _grass and _objects)


func _cut(things: Array) -> void:
	_sun.shadow_enabled = _has_shadow and not "shadow" in things
	_world.environment = _plain_sky if "sky" in things else _sky
	for water: MeshInstance3D in _waters:
		water.material_override = _waters[water][1 if "sea" in things else 0]
	for node: Node3D in _grass:
		node.visible = not "grass" in things
	for node: Node3D in _objects:
		node.visible = not "objects" in things
	get_window().msaa_3d = Viewport.MSAA_DISABLED if "smooth" in things else _smooth
	get_window().scaling_3d_scale = SMALLER if "scale" in things else 1.0


## Between two recorded poses, as jeu/journal/journal.gd does.
func _place() -> void:
	var i := _poses.bsearch_custom(_clock_s, func(pose: Array, at_s: float) -> bool: return pose[0] < at_s)
	i = clampi(i, 1, _poses.size() - 1)
	var before: Array = _poses[i - 1]
	var after: Array = _poses[i]
	var ratio := clampf(inverse_lerp(before[0], after[0], _clock_s), 0.0, 1.0)
	_ball.global_position = _get_vector(before, 1).lerp(_get_vector(after, 1), ratio)
	_camera.global_position = _get_vector(before, 4).lerp(_get_vector(after, 4), ratio)
	_camera.global_basis = Basis(_get_turn(before).slerp(_get_turn(after), ratio))
	_camera.fov = _game.get_node("Camera").fov  # the phone may be unfolded


func _get_vector(pose: Array, first: int) -> Vector3:
	return Vector3(pose[first], pose[first + 1], pose[first + 2])


func _get_turn(pose: Array) -> Quaternion:
	return Quaternion(pose[7], pose[8], pose[9], pose[10]).normalized()


func _run() -> Array[Dictionary]:
	var warm_up := int(_ask("bench.open()"))
	for i in TRIALS.size():
		_cut(TRIALS[i][1])
		_clock_s = _from_s + COUNTED_S * i / TRIALS.size()
		await _wait_until(_clock_s + WARM_UP_S)
	var has_card := "card" in _read(warm_up)

	var lists: Array[int] = []
	var lines: Array[Dictionary] = []
	for i in TRIALS.size():
		_cut(TRIALS[i][1])
		_clock_s = _from_s - SETTLE_S
		if not has_card:
			await _make_heavy()
		await _wait_until(_from_s)
		_was_held = true
		_picture_count = 0
		_triangles = 0.0
		_calls = 0.0
		lists.append(int(_ask("bench.open()")))
		await _wait_until(_from_s + COUNTED_S)
		var size := Vector2(get_window().size) / GameScreen.density
		lines.append({"essai": i + 1, "largeur": roundf(size.x), "hauteur": roundf(size.y), "doigt": int(_was_held), "dessins": _draws,
				"triangles": roundf(_triangles / _picture_count), "appels": roundf(_calls / _picture_count)})
		_ask("bench.close()")
		_draws = 1
	await get_tree().create_timer(0.5).timeout  # the last answers of the card
	for i in lines.size():
		_add_times(lines[i], _read(lists[i]))
		_send(lines[i])
	return lines


## Twice as many drawings, as long as the pictures come too fast to tell their cost.
func _make_heavy() -> void:
	for i in 3:  # one of the first pictures after a cut can take a second or two
		await get_tree().process_frame
	await _wait_until(_clock_s + HEAVY_STEP_S)
	while _draws < MOST_DRAWS:
		_clock_s = _from_s - SETTLE_S
		var list := int(_ask("bench.open()"))
		await _wait_until(_clock_s + HEAVY_STEP_S)
		var found := _read(list)
		if not found.images or found.median >= HEAVY_MS:
			break
		_draws *= 2
	_ask("bench.close()")
	_clock_s = _from_s - SETTLE_S


func _wait_until(clock_s: float) -> void:
	while _clock_s < clock_s:
		await get_tree().process_frame


## Milliseconds of one drawing, with the names of the site. No « carte » when the browser does not tell it.
func _add_times(line: Dictionary, found: Dictionary) -> void:
	line.images = found.images
	var names := {"mean": "moyenne", "median": "mediane", "p95": "p95", "worst": "pire", "engine": "processeur", "card": "carte"}
	for name: String in names:
		if name in found:
			line[names[name]] = snappedf(found[name] / line.dessins, 0.01)


func _ask(code: String) -> Variant:
	return JavaScriptBridge.eval(code, true)


func _read(list: int) -> Dictionary:
	return JSON.parse_string(_ask("bench.read(%d)" % list))


## As jeu/journal/journal.gd, which does not know this kind of line.
func _send(line: Dictionary) -> void:
	var whole := {"kind": "banc", "t": snappedf(Time.get_ticks_msec() / 1000.0, 0.01)}
	whole.merge(line)
	_ask("window.parent.postMessage({uraviton: %s}, window.location.origin)" % JSON.stringify(whole))


## For navigateur_banc.py only.
func _tell(state: String) -> void:
	_ask("window.bench_state = '%s'" % state)


func _show_results(lines: Array[Dictionary]) -> void:
	_game.queue_free()
	_game = null
	_phrase.queue_free()
	var paper := ColorRect.new()
	paper.color = Color("0d1f38")
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(paper)
	var sheet := VBoxContainer.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	paper.add_child(sheet)
	sheet.add_child(_write("%s   %d x %d" % [_words.bench_done, lines[0].largeur, lines[0].hauteur], 17))
	var grid := GridContainer.new()
	grid.columns = 2 if GameScreen.is_lying() else 1
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 0)
	sheet.add_child(grid)
	for line in lines:
		grid.add_child(_describe(line))
	_tell("done")


func _describe(line: Dictionary) -> Control:
	var block := VBoxContainer.new()
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.size_flags_vertical = Control.SIZE_EXPAND_FILL
	block.add_theme_constant_override("separation", -3)
	var head := HBoxContainer.new()
	var title := _write(TRIALS[line.essai - 1][0], 17)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_write(_ms(line, "moyenne") + " ms", 23, Color("ffd35c")))
	block.add_child(head)
	block.add_child(_write("médian %s   95 %% %s   pire %s%s" % [_ms(line, "mediane"), _ms(line, "p95"), _ms(line, "pire"), "" if line.doigt else "   doigt levé"], 14))
	block.add_child(_write("processeur %s   carte %s   %d k triangles   %d appels%s" % [_ms(line, "processeur"), _ms(line, "carte"), roundi(line.triangles / 1000.0), line.appels,
			"   x%d" % line.dessins if line.dessins > 1 else ""], 13, Color("b9cbe4")))
	return block


func _ms(line: Dictionary, name: String) -> String:
	return ("%.1f" % line[name]).replace(".", ",") if name in line else "?"


func _write(text: String, size: int, ink := Color("f7edd6")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", ink)
	label.add_theme_color_override("font_outline_color", Color("0d1f38"))
	label.add_theme_constant_override("outline_size", 6)
	return label
