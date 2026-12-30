# Tells what costs time on a phone: plays ten seconds of a real play again and again, each time with one thing changed, and shows the times of the pictures.
# Never in the published game: espace/developpeur/banc.py puts it in a copy, with the other files of this folder and trajet.json. How to read it: docs/developpeur/banc.md.
extends Node

const LEVEL := "res://niveaux/tutoriel.json"
const FONT := preload("res://interface/vegur_gras.otf")
## The game as it is comes three times: if it gets slower, the phone got hot and the others are to be read with care.
const TRIALS := [
	["Tout, cases de %d m", []],  # cell_m of the game
	["Lissage 2x", ["2x"]],
	["Lissage FXAA", ["fxaa"]],
	["Sans lissage", ["smooth"]],
	["Résolution 0,75", ["scale"]],
	["Sans objets", ["objects"]],
	["Tout, au milieu", []],
	["Paquets d’avant", ["old"]],
	["Cases de 48 m", ["48"]],
	["Cases de 16 m", ["16"]],
	["Vraie bille qui roule", ["ball"]],
	["Tout, à la fin", []],
]
const WARM_UP_S := 0.6  # for each trial: what the phone prepares once must not count
const SETTLE_S := 1.2  # at the beginning of each trial, not counted
const COUNTED_S := 6.5
const TRIANGLES_STEP_S := 0.25  # between two places where they are counted, once everything is measured
const SMALLER := 0.75
## Drawings in each picture, the same for all the trials. A picture waits for the screen: at 59 Hz, one drawing is then known by steps of 17 / 10 = 1.7 ms.
const DRAWS := 10
## A picture of ten drawings is long: without this, the engine would forget a part of the time and the real ball would compute less than in the game.
const MOST_STEPS_PER_PICTURE := 240
## The groups before M106: the low things by squares of 48 m, the rare ones by 1000 m, the others by strips of 48 m.
const RARE := ["ruine_mur", "ruine_colonne", "cloture", "cloture_cassee", "tronc_couche", "souche_creuse", "rocher_mousse", "chene_large", "sapin_touffu", "rocher"]

var _game: Node3D
var _camera := Camera3D.new()
var _ball: MeshInstance3D
var _poses: Array  # t, ball x y z, camera x y z, camera quaternion x y z w
var _from_s := 0.0  # where the counted part begins
var _gestures: Array  # t, slide x y in pixels of the phone
var _ball_from_s := 0.0  # where the recorded ball still waits at the start of the level
var _real_ball: RigidBody3D
var _real_clock_s := 0.0  # of the real ball, on the recorded play
var _next_gesture := 0
var _clock_s := 0.0  # on the recorded play
var _last_usec := 0
var _draws := 1
var _fingers := {}
var _was_held := true  # during the whole trial
var _picture_count := 0
var _calls := 0.0

var _objects := {}  # name of a cut, "" for the game as it is: the same things, in other groups
var _cell_m: float
var _smooth: Viewport.MSAA
var _fxaa: CanvasLayer = load("res://fxaa.gd").new()
var _given := {}  # number of a trial: samples of each pixel that the browser really gave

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
	_gestures = play.gestures
	_ball_from_s = play.ball_from_s
	set_physics_process(false)
	Engine.max_physics_steps_per_frame = MOST_STEPS_PER_PICTURE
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
	_calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)  # of one drawing, the last
	_place()
	for i in _draws - 1:
		RenderingServer.force_draw(false)


## The real ball gets the recorded gestures by the door of the finger. The picture still follows the recorded play: it is drawn as in the other trials.
func _physics_process(delta: float) -> void:
	_real_clock_s += delta
	while _next_gesture < _gestures.size() and _gestures[_next_gesture][0] <= _real_clock_s:
		_real_ball.push(Vector2(_gestures[_next_gesture][1], _gestures[_next_gesture][2]))
		_next_gesture += 1


## The whole game runs, its ball waiting at the start: only its drawing and the view follow the recorded play. The finger reaches nothing in it.
func _open_game() -> void:
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = LEVEL
	add_child(_game)
	for node: Node in [Journal] + _game.find_children("*", "", true, false):
		node.set_process_input(false)
		node.set_process_unhandled_input(false)
	Journal.set_process(false)  # no trace and no « images »: this is not a play
	_game.set_process(false)  # it only watches the pace, and would cut the smoothing
	_real_ball = _game.get_node("Bille")
	_ball = _game.get_node("Bille/Dessin")
	_ball.top_level = true
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	add_child(_camera)
	for node: Node3D in [_ball, _camera]:
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.make_current()

	GameScreen.smoothing = GameScreen.Smoothing.MSAA_4X  # each trial is compared to 4x, and lays its own FXAA
	_smooth = get_window().msaa_3d
	_fxaa.hide()
	add_child(_fxaa)
	var things: Array[Node] = []
	for node in _game.get_node("Terrain").find_children("*", "MultiMeshInstance3D", true, false):
		if not node.name.begins_with("Herbe") and not node.name.begins_with("Papillons"):
			things.append(node)
	assert(things)
	_cell_m = things[0].get_parent().cell_m
	_objects[""] = things
	_objects["old"] = _regroup(things, func(kind: String, is_low: bool, at: Vector3) -> Vector2i:
		return Vector2i(floori(at.x / 48.0) if is_low else 0, floori(at.z / (1000.0 if kind in RARE else 48.0))))
	for cell: int in [48, 16]:
		_objects[str(cell)] = _regroup(things, func(_kind: String, _is_low: bool, at: Vector3) -> Vector2i:
			return Vector2i(floori(at.x / cell), floori(at.z / cell)))


## The same models at the same places, seen from as far, drawn by other groups. Hidden: they cost nothing until their trial.
func _regroup(things: Array[Node], get_cell: Callable) -> Array[Node]:
	var groups := {}  # [kind, seen from so far, cell] -> [one of its nodes, places]
	for node: MultiMeshInstance3D in things:
		var kind := node.name.rstrip("0123456789")
		for i in node.multimesh.instance_count:
			var place := node.transform * node.multimesh.get_instance_transform(i)
			var key := [kind, node.visibility_range_end, get_cell.call(kind, node.visibility_range_end > 0.0, place.origin)]
			groups.get_or_add(key, [node, []])[1].append(place)
	var made: Array[Node] = []
	for group: Array in groups.values():
		var places: Array = group[1]
		var middle := Vector3.ZERO  # as _add_all of ile.gd
		for place: Transform3D in places:
			middle += place.origin / places.size()
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = group[0].multimesh.mesh
		many.instance_count = places.size()
		for i in places.size():
			many.set_instance_transform(i, places[i].translated(-middle))
		var look: MultiMeshInstance3D = group[0].duplicate()
		look.multimesh = many
		look.position = middle
		look.hide()
		group[0].get_parent().add_child(look)
		made.append(look)
	return made


func _cut(things: Array) -> void:
	var shown := ""
	for cut: String in things:
		if cut in _objects:
			shown = cut
	for groups: String in _objects:
		for node: Node3D in _objects[groups]:
			node.visible = groups == shown and not "objects" in things
	_fxaa.visible = "fxaa" in things
	get_window().msaa_3d = Viewport.MSAA_2X if "2x" in things else Viewport.MSAA_DISABLED if "smooth" in things or "fxaa" in things else _smooth
	get_window().scaling_3d_scale = SMALLER if "scale" in things else 1.0


## The game starts again, with or without the gestures.
func _roll(is_rolling: bool) -> void:
	_game._begin()
	_real_clock_s = _ball_from_s
	_next_gesture = 0
	set_physics_process(is_rolling)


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
	var draws := int(_ask("window.bench_draws || %d" % DRAWS))  # navigateur_banc.py asks for less: no graphics card there
	for i in TRIALS.size():
		_ask("bench.given = 0")
		_cut(TRIALS[i][1])
		_clock_s = _from_s + COUNTED_S * i / TRIALS.size()
		await _wait_until(_clock_s + WARM_UP_S)
		_given[i + 1] = int(_ask("bench.given"))

	var lists: Array[int] = []
	var lines: Array[Dictionary] = []
	for i in TRIALS.size():
		_tell("essai %d" % (i + 1))
		_cut(TRIALS[i][1])
		_draws = draws
		_clock_s = _from_s - SETTLE_S
		if "ball" in TRIALS[i][1]:
			_clock_s = _ball_from_s
			_roll(true)
		await _wait_until(_from_s)
		_was_held = true
		_picture_count = 0
		_calls = 0.0
		lists.append(int(_ask("bench.open()")))
		await _wait_until(_from_s + COUNTED_S)
		var size := Vector2(get_window().size) / GameScreen.density
		lines.append({"essai": i + 1, "largeur": roundf(size.x), "hauteur": roundf(size.y), "doigt": int(_was_held), "dessins": _draws,
				"triangles": 0, "appels": roundf(_calls / maxi(_picture_count, 1))})
		_ask("bench.close()")
		if "ball" in TRIALS[i][1]:
			_tell_ball()
			_roll(false)
	_draws = 1
	await get_tree().create_timer(0.5).timeout  # the last answers of the card
	var counter: RefCounted = load("res://compte.gd").new()
	for i in lines.size():
		_cut(TRIALS[i][1])
		lines[i].triangles = _count_triangles(counter)
		_add_times(lines[i], _read(lists[i]))
		_send(lines[i])
	return lines


## The true ones, on average over the counted part.
func _count_triangles(counter: RefCounted) -> float:
	var nodes := _game.find_children("*", "MeshInstance3D", true, false) + _game.find_children("*", "MultiMeshInstance3D", true, false)
	var sum := 0.0
	var steps := int(COUNTED_S / TRIANGLES_STEP_S)
	for i in steps:
		_clock_s = _from_s + (i + 0.5) * TRIANGLES_STEP_S
		_place()
		sum += counter.count(nodes, _camera, get_window().size.x).x
	return roundf(sum / steps)


func _wait_until(clock_s: float) -> void:
	while _clock_s < clock_s:
		await get_tree().process_frame


## Milliseconds of one drawing, with the names of the site. No « carte » when the browser does not tell it. No time and no « appels » without a picture.
func _add_times(line: Dictionary, found: Dictionary) -> void:
	line.images = found.images
	if not found.images:
		line.erase("appels")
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


## For navigateur_banc.py only: how far the real ball went from the recorded one, and whether it had all its time.
func _tell_ball() -> void:
	var place := _real_ball.global_position
	_ask("window.bench_ball = '%s'" % ("vraie bille à %.1f m de l’enregistrée, à %.1f m du départ, %.1f m/s ; %.2f s jouées pour %.2f" % [
			place.distance_to(_ball.global_position), place.distance_to(_game.level.start.place), _real_ball.linear_velocity.length(),
			_real_clock_s - _ball_from_s, _clock_s - _ball_from_s]))


func _show_results(lines: Array[Dictionary]) -> void:
	_game.queue_free()
	_game = null
	_phrase.queue_free()
	var paper := ColorRect.new()
	paper.color = Color("0d1f38")
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(paper)
	var sheet := VBoxContainer.new()
	sheet.position = Vector2(10, 10)
	paper.add_child(sheet)
	sheet.add_child(_write("%s   %d x %d" % [_words.bench_done, lines[0].largeur, lines[0].hauteur], 17))
	var grid := GridContainer.new()
	grid.columns = 2 if GameScreen.is_lying() else 1
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 0)
	sheet.add_child(_write("lissages permis : %s   (couleurs du jeu : %s)" % [_ask("bench.allowed('RGBA8')"), _ask("bench.allowed('RGB10_A2')")], 14))
	sheet.add_child(grid)
	for line in lines:
		grid.add_child(_describe(line))
	var room := get_viewport().get_visible_rect().size - Vector2(20, 20)
	var fit := minf(1.0, room.y / sheet.get_combined_minimum_size().y)  # one picture of the screen must hold them all
	sheet.scale = Vector2(fit, fit)
	sheet.size = room / fit
	_tell("done")


func _describe(line: Dictionary) -> Control:
	var block := VBoxContainer.new()
	block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.size_flags_vertical = Control.SIZE_EXPAND_FILL
	block.add_theme_constant_override("separation", -3)
	var head := HBoxContainer.new()
	var name_: String = TRIALS[line.essai - 1][0]
	if "2x" in TRIALS[line.essai - 1][1]:
		name_ += ", vrai" if _given[line.essai] == 2 else " : le téléphone fait %dx" % _given[line.essai]
	var title := _write(name_ % _cell_m if "%d" in name_ else name_, 17)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_write(_ms(line, "moyenne") + " ms" if line.images else "aucune image", 23, Color("ffd35c") if line.images else Color("ff8a73")))
	block.add_child(head)
	if not line.images:
		block.add_child(_write("rien à mesurer : cet essai ne compte pas", 14))
		return block
	block.add_child(_write("médian %s   95 %% %s   pire %s%s" % [_ms(line, "mediane"), _ms(line, "p95"), _ms(line, "pire"), "" if line.doigt else "   doigt levé"], 14))
	block.add_child(_write("processeur %s   carte %s   %d k triangles   %d appels%s" % [_ms(line, "processeur"), _ms(line, "carte"), roundi(line.triangles / 1000.0), line.appels,
			"   x%d" % line.dessins], 13, Color("b9cbe4")))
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
