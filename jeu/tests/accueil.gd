# The home island, at both stages: the ball is never lost, hidden nor held, its way crosses nothing, real touches open each place, the card of the level comes when the ball rests on the islet, and « Jouer » opens the level.
extends Node

const HOME := preload("res://accueil/accueil.tscn")
const SIZES: Array[Vector2i] = [Vector2i(390, 844), Vector2i(390, 665), Vector2i(360, 640), Vector2i(300, 700), Vector2i(720, 800), Vector2i(932, 516)]
const SLIDE_PX := 100.0  # of the phone
const PUSH_COUNT := 60
const GAP_M := 0.02
const ROAD_GAP_M := 0.1  # around the round shape that stands for a place
const BUTTON_TOP_PX := 95.0  # « Jouer », from the bottom of the screen
const LONGEST_JUMP_M := 1.0
const SKIP_FRAME := 30
const ISLET_HALF := Vector2(2.2, 1.8)
const ROLL_FROM: Array[Vector2] = [Vector2.ZERO, Vector2(0.0, 1.0), Vector2(-1.0, 0.3), Vector2(1.0, 0.3)]  # pushed this way before « Jouer »

var _failures := 0
var _least_px := INF  # between the ball that rolls and the edge of the screen
var _home: Home
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = 5
	for stage in 2:
		for size in SIZES:
			get_window().size = size
			await _open(stage)
			_check_taps(stage, size)
			_check_names(stage, size)
			await _check_ball(stage, size)
			_home.free()
			for from in ROLL_FROM:
				await _check_roll(stage, size, from, false)
				await _check_roll(stage, size, from, true)
		await _check_ways(stage)
	for size in SIZES:
		get_window().size = size
		await _open(1, true)
		_check_taps(1, size)
		_check_names(1, size)
		_home.free()
	get_window().size = SIZES[2]
	await _open(1, true)
	await _check_ball(1, SIZES[2])
	_home.free()
	await _check_ways(1, true)
	await _check_reach()
	await _check_places()
	await _check_book()
	await _check_gesture()
	await _check_slide()
	await _check_force()
	await _check_turn()
	for stage in 2:
		await _check_sent(stage)
		await _check_free(stage)
		await _check_crossed(stage)
	await _check_level(false)
	await _check_level(true)
	print("la boule qui roule reste à %.0f px du bord de l'écran au moins" % _least_px)
	get_tree().quit(1 if _failures else 0)


func _check(rule: String, is_true: bool) -> void:
	if not is_true:
		_failures += 1
		printerr("ECHEC ", rule)


func _open(stage: int, has_friends := false) -> void:
	var path := "user://accueil_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	if stage:
		memory.add_feat("arrivee")
		memory.choose_ball("jaune")
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	DirAccess.remove_absolute(path)
	if has_friends:
		_home._show_friends(true)
	await _wait(0.1)


func _wait(duration_s: float) -> void:
	for i in ceili(duration_s * 60.0):
		await get_tree().process_frame


func _touch(at: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = is_pressed
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
	await get_tree().process_frame


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
	await get_tree().process_frame


func _tap(at: Vector2) -> void:
	await _touch(at, true)
	await _touch(at, false)


func _get_ball() -> HomeBall:
	return _home.get_node("Boule")


func _get_places() -> HomePlaces:
	return HomePlaces.find_in(_home)


## with_behind: nor hidden behind a place. The road may pass there: the camera goes with the ball.
func _is_clear(flat: Vector2, stage: int, with_behind: bool, gap_m: float) -> bool:
	for solids: Dictionary in [HomePlaces.SOLIDS, HomePlaces.HIDDEN] if with_behind else [HomePlaces.SOLIDS]:
		for name: String in solids:
			var solid: Dictionary = solids[name][stage]
			if solid and _get_places().is_there(name) and flat.distance_to(HomePlaces.find_nearest(solid, HomePlaces.STAGES[stage][name], flat)) < solid.radius_m + HomePlaces.BALL_RADIUS_M - gap_m:
				return false
	for solid: Vector3 in HomePlaces.ROUNDS[stage]:
		if flat.distance_to(Vector2(solid.x, solid.y)) < solid.z + HomePlaces.BALL_RADIUS_M - gap_m:
			return false
	return true


## Or on the islet, or in the mouth of the bridge, which is as wide on both sides of the point where the bridge begins.
func _is_on_road(flat: Vector2) -> bool:
	var road := _get_places().road
	var at := HomePlaces.STAGES[_get_places().stage]
	if ((flat - at.ilot) / ISLET_HALF).length() < 1.0:
		return true
	var from_islet: Vector2 = flat - at.ilot
	if from_islet.y > 0.0 and from_islet.y < HomePlaces.BRIDGE_END_M and absf(from_islet.x - HomePlaces.BRIDGE_SIDE_M) < HomePlaces.BRIDGE_WIDTH_M / 2.0:  # the end of the planks
		return true
	var end := road.get_closest_point(Vector3(at.ilot.x, HomePlaces.GROUND_M, at.north_m + 0.25))
	var into_land := flat.y - end.z
	if into_land > -GAP_M and into_land < HomePlaces.MOUTH_M + GAP_M and absf(flat.x - end.x) < HomePlaces.ROAD_HALF_M + into_land + GAP_M:
		return true
	var near := road.get_closest_point(Vector3(flat.x, HomePlaces.GROUND_M, flat.y))
	return flat.distance_to(Vector2(near.x, near.z)) < HomePlaces.ROAD_HALF_M + GAP_M


## A finger that slides from here, in 0.15 s. px: of the screen.
func _flick(from: Vector2, travel_px: Vector2) -> void:
	await _touch(from, true)
	for i in 9:
		await _drag(from + travel_px * (i + 1) / 9.0)
	await _touch(from + travel_px, false)


func _is_card_open() -> bool:
	return _home.place == "ilot" and _home._sheet == _home.get_node("FeuilleNiveau") and _home._sheet.visible


func _get_flat() -> Vector2:
	return Vector2(_get_ball().global_position.x, _get_ball().global_position.z)


func _is_on_land(flat: Vector2, stage: int) -> bool:
	var at := HomePlaces.STAGES[stage]
	return ((flat - at.middle) / at.room).length() < 1.0 + GAP_M


func _check_taps(stage: int, size: Vector2i) -> void:
	var title := "étape %d, %s" % [stage, size]
	for name in Home.PLACES:
		var zone := _home.get_zone(name)
		if not stage and name == "arbre":
			_check("%s : pas de livre, rien à toucher à sa place" % title, _home.find_place(zone.get_center()) == "")
			continue
		if name == "amis" and not _get_places().has_friends:
			_check("%s : pas d'amis, rien à toucher à leur place" % title, _home.find_place(zone.get_center()) == "")
			continue
		_check("%s : %s se touche au pouce (%s)" % [title, name, zone.size], minf(zone.size.x, zone.size.y) >= Home.SMALLEST_TOUCH_PX - 0.1)
		_check("%s : %s est dans l'écran (%s)" % [title, name, zone], get_viewport().get_visible_rect().encloses(zone.grow(-4.0)))
		_check("%s : le milieu de %s le touche, sauf vide" % [title, name], _home.find_place(zone.get_center()) == (name if stage or name == "ilot" else ""))
	var ring := (_home.get_node("Camera") as Camera3D).unproject_position(_get_ball().global_position)
	_check("%s : la boule n'est pas un lieu" % title, _home.find_place(ring) == "")


func _check_names(stage: int, size: Vector2i) -> void:
	var names: PlaceNames = _home._buttons._names
	var boxes: Array[Rect2] = []
	var expected := ["atelier", "arbre"] if stage else []
	if _get_places().has_friends:
		expected.append("amis")
	_check("étape %d, %s : l'atelier et le livre ont leur nom, sauf le premier jour ; les amis quand ils sont là" % [stage, size], names._shown.keys() == expected)
	for name: String in names._shown:
		var box := names._get_box(name)
		box.position += names.get_shift(name)
		for other in boxes:
			_check("étape %d, %s : les noms ne se touchent pas (%s, %s)" % [stage, size, box, other], not other.intersects(box))
		_check("étape %d, %s : le nom de %s est dans l'écran (%s)" % [stage, size, name, box], get_viewport().get_visible_rect().encloses(box))
		boxes.append(box)
		if name == "arbre":
			var camera: Camera3D = _home.get_node("Camera")
			var small := HomePlaces.ISLET_ROUNDS[1]  # the tree of the islet
			var to_small := box.get_center().distance_to(camera.unproject_position(_get_places().get_marker("ilot").position + Vector3(small.x, 1.0, small.y)))
			var to_big := box.get_center().distance_to(camera.unproject_position(_get_places().get_marker(name).position + Vector3.UP * 2.0))
			_check("étape %d, %s : le nom est deux fois plus près du livre (%.0f px) que de l'arbre de l'îlot (%.0f px)" % [stage, size, to_big, to_small], 2.0 * to_big < to_small)


## Pushed anywhere, hard, for a long time.
func _check_ball(stage: int, size: Vector2i) -> void:
	var title := "étape %d, %s" % [stage, size]
	var camera: Camera3D = _home.get_node("Camera")
	var screen := get_viewport().get_visible_rect().size
	var is_kept := true
	var lowest := 0.0
	var is_shown := true
	var card: Sheet = _home.get_node("FeuilleNiveau")
	var button: Rect2 = _home.get_node("AccueilBoutons/Jouer").get_global_rect()
	var is_free := true
	for i in PUSH_COUNT:
		_get_ball().push(Vector2.from_angle(_random.randf() * TAU) * 200.0)
		for frame in 40:
			await get_tree().process_frame
			var middle := _get_ball().global_position
			var flat := Vector2(middle.x, middle.z)
			is_kept = is_kept and (_is_clear(flat, stage, true, GAP_M) and _is_on_land(flat, stage) or _is_on_road(flat))
			var at := camera.unproject_position(middle)
			var radius_px := camera.unproject_position(middle + Vector3.RIGHT * HomePlaces.BALL_RADIUS_M).distance_to(at)
			lowest = maxf(lowest, at.y + radius_px)
			if card.visible:
				is_free = is_free and not (card.get_node("Papier") as Control).get_global_rect().grow(radius_px).has_point(at)
			is_free = is_free and not button.grow(radius_px).has_point(at)
			is_shown = is_shown and at.x > radius_px and at.x < screen.x - radius_px
	_check("%s : la boule reste sur l'herbe ou le chemin, jamais dans un lieu ni derrière" % title, is_kept)
	_check("%s : la boule reste dans l'écran" % title, is_shown)
	_check("%s : la boule ne passe pas sous « Jouer » ni sous la carte (%.0f sur %.0f)" % [title, lowest, screen.y], is_free and (GameScreen.is_lying() or lowest < screen.y - BUTTON_TOP_PX))


## The whole ball is on the screen from « Jouer » to the sheet, above it at the end.
func _check_roll(stage: int, size: Vector2i, from: Vector2, is_skipped: bool) -> void:
	var title := "étape %d, %s, poussée %s%s" % [stage, size, from, ", passé" if is_skipped else ""]
	await _open(stage)
	if from:
		for i in 60:
			_get_ball().push(from * 200.0)
			await get_tree().process_frame
		_get_ball().speed = Vector2.ZERO
	var camera: Camera3D = _home.get_node("Camera")
	var screen := get_viewport().get_visible_rect().size
	await _tap(_home.get_node("AccueilBoutons/Jouer").get_global_rect().get_center())
	var least := INF
	var frame := 0
	while not _home.is_still() or not _home._sheet:
		var middle := _get_ball().global_position
		var at := camera.unproject_position(middle)
		var radius_px := camera.unproject_position(middle + camera.global_basis.x * _get_ball().scale.x).distance_to(at)
		var end := screen - (_home._sheet.covered if _home._sheet and _home.is_still() else Vector2.ZERO)
		var room := minf(minf(at.x, end.x - at.x), minf(at.y, end.y - at.y)) - radius_px
		if room < least:
			least = room
		await get_tree().process_frame
		frame += 1
		if is_skipped and frame == SKIP_FRAME:
			await _tap(screen / 2.0)
	_check("%s : la boule qui roule reste à l'écran (%.0f px)" % [title, least], least > 0.0)
	_least_px = minf(_least_px, least)
	_home.free()


## With the friends: from the ring, the ball goes everywhere it can stand, no corner is closed, and it stands everywhere it did without them but near them.
func _check_reach() -> void:
	await _open(1, true)
	var places := _get_places()
	var at := HomePlaces.STAGES[1]
	var with_friends := _get_free_places(places)
	places.has_friends = false
	var without := _get_free_places(places)
	places.has_friends = true
	var lost := 0
	for cell: Vector2i in without:
		if cell not in with_friends:
			lost += 1
			_check("amis : %s est perdu loin d'eux" % (Vector2(cell) / 10.0), (Vector2(cell) / 10.0).distance_to(at.amis) < HomePlaces.SOLIDS.amis[1].radius_m + HomePlaces.BALL_RADIUS_M)
	var reached := {Vector2i(0, 8): true}  # the ring
	var queue: Array[Vector2i] = [Vector2i(0, 8)]
	while queue:
		var cell: Vector2i = queue.pop_back()
		for x in range(-1, 2):
			for z in range(-1, 2):
				var next := cell + Vector2i(x, z)
				if next in with_friends and next not in reached:
					reached[next] = true
					queue.append(next)
	_check("amis : la boule va partout où elle peut se tenir (%d sur %d)" % [reached.size(), with_friends.size()], reached.size() == with_friends.size())
	print("amis : %d places de moins sur %d" % [lost, without.size()])
	_home.free()


## Every 0.1 m on the land, in tenths of a metre.
func _get_free_places(places: HomePlaces) -> Dictionary:
	var found := {}
	for x in range(-50, 51):
		for z in range(-80, 51):
			var place := Vector2(x, z) / 10.0
			if places.is_on_land(place) and places.keep_in(place).distance_to(place) < 0.001:
				found[Vector2i(x, z)] = true
	return found


func _check_ways(stage: int, has_friends := false) -> void:
	await _open(stage, has_friends)
	var places := _get_places()
	var at := HomePlaces.STAGES[stage]
	var foot := places.road.get_point_position(places.road.point_count - 1)
	var longest := 0.0
	for x in range(-10, 11):
		for z in range(-10, 21):  # the islet and its bridge too
			var from: Vector2 = at.middle + Vector2(x, z) / 10.0 * at.room
			if z > 10:
				from = at.ilot + Vector2(x * 0.15, (z - 11) * 0.4 - 1.2)
			if places.keep_in(from).distance_to(from) > 0.001:
				continue
			var way := places.make_way(from, "ilot")
			longest = maxf(longest, way.get_baked_length())
			var is_clear := true
			var jump := 0.0
			for i in way.point_count:
				var place := way.get_point_position(i)
				is_clear = is_clear and _is_clear(Vector2(place.x, place.z), stage, false, ROAD_GAP_M)
				if i:
					jump = maxf(jump, place.distance_to(way.get_point_position(i - 1)))
			_check("étape %d : le trajet depuis %s ne traverse rien" % [stage, from], is_clear)
			_check("étape %d : le trajet depuis %s est d'un seul tenant (%.2f m)" % [stage, from, jump], jump < LONGEST_JUMP_M)
			_check("étape %d : le trajet depuis %s part de la boule et finit au mât" % [stage, from], Vector2(way.get_point_position(0).x, way.get_point_position(0).z).distance_to(from) < 0.01 and way.get_point_position(way.point_count - 1).distance_to(foot) < 0.01)
	print("étape %d : trajet le plus long %.1f m" % [stage, longest])
	_home.free()


## The place in the middle of what its sheet leaves, in 0.4 s, and back.
func _check_places() -> void:
	await _open(1)
	var camera: HomeCamera = _home.get_node("Camera")
	var before := camera.global_transform
	for name: String in ["atelier", "arbre"]:
		var sheet: Sheet = _home._sheets[name]
		await _tap(_home.get_zone(name).get_center())
		await _wait(Home.MOVE_S + 0.05)
		_check("un appui ouvre %s" % name, _home.place == name and sheet.visible)
		_check("%s : la caméra et la feuille sont arrivées" % name, _home.is_still() and is_equal_approx(-sheet.get_node("Papier").offset_top, sheet.height))
		var screen_height := get_viewport().get_visible_rect().size.y
		_check("%s : la feuille prend toute la hauteur" % name, is_equal_approx(sheet.height, screen_height))
		_check("%s : la caméra le garde en haut" % name, _home.get_zone(name).get_center().y < screen_height - sheet.covered.y)
		_check("%s : son nom ne revient plus" % name, _home._has_name(name) == false)
		await _tap(sheet.get_node("Papier/Retour").get_global_rect().get_center())
		await _wait(Home.MOVE_S + 0.05)
		_check("%s : retour sur l'île" % name, _home.place == "" and not sheet.visible and camera.global_transform.is_equal_approx(before))
	var looks: Array = [_get_ball().material_override]
	_home.get_node("FeuilleAtelier").ball_shown.emit("rouge")
	looks.append(_get_ball().material_override)
	_check("l'atelier montre la boule touchée", looks == [Balls.get_look("jaune"), Balls.get_look("rouge")])
	_check("l'île la pose sur le rond de l'atelier, l'autre sur l'étagère", _home._island._shown == "rouge" and _home._island._shelf == _home.memory.balls and _home._island._balls.get_child_count() == 2)
	_home.free()


## The book took the place of the tree: who had touched the tree still reads the name of the book, until the first touch.
func _check_book() -> void:
	await _open(1)
	var path := _home.memory._path
	_home.memory.touch_place("arbre")
	_home.free()
	_home = HOME.instantiate()
	_home.memory = GameMemory.new(path)
	add_child(_home)
	await _wait(0.1)
	var names: PlaceNames = _home._buttons._names
	_check("arbre déjà touché : le livre a encore son nom", "arbre" in names._shown)
	await _tap(names._get_box("arbre").get_center() + names.get_shift("arbre"))
	await _wait(Home.MOVE_S + 0.05)
	_check("un appui sur le nom ouvre le livre", _home.place == "arbre" and _home._sheet.visible)
	_home.free()
	_home = HOME.instantiate()
	_home.memory = GameMemory.new(path)
	add_child(_home)
	await _wait(0.1)
	_check("livre touché : son nom ne revient plus", "arbre" not in _home._buttons._names._shown)
	_home.free()
	DirAccess.remove_absolute(path)


## The gesture itself belongs to the browser (espace/developpeur2/navigateur_retour.py): here, what the island does when it is told of it.
func _check_gesture() -> void:
	await _open(1)
	_home._close_down_to(0)
	_check("geste retour, rien d'ouvert : rien ne change", _home.place == "" and _home._get_depth() == 0)
	for name: String in ["atelier", "arbre"]:
		await _tap(_home.get_zone(name).get_center())
		_check("%s : le geste a quelque chose à fermer dès l'appui" % name, _home._get_depth() == 1)
		await _wait(0.1)
		_home._close_down_to(0)
		_check("%s : le geste retour ferme la feuille qui monte" % name, _home.place == "" and _home._get_depth() == 0)
		await _wait(Home.MOVE_S)
		await _tap(_home.get_zone(name).get_center())
		await _wait(Home.MOVE_S + 0.05)
		_home._close_down_to(0)
		await _wait(Home.MOVE_S + 0.05)
		_check("%s : le geste retour ferme la feuille, l'île reste" % name, _home.place == "" and not _home._sheets[name].visible and _home._buttons.get_node("Jouer").visible)
	_home._go_to("ilot")
	await _wait(0.1)
	_check("la carte de l'îlot n'est pas au geste retour", _home.place == "ilot" and _home._get_depth() == 0)
	_home.free()


func _check_slide() -> void:
	await _open(0)
	var at := _home.get_zone("atelier").get_center()
	var before := _get_ball().global_position
	await _touch(at, true)
	for i in 5:
		await _drag(at + Vector2(12.0, 12.0) * (i + 1))
	await _touch(at + Vector2(60.0, 60.0), false)
	await _wait(1.0)
	_check("un doigt qui glisse sur un lieu pousse la boule", _home.place == "" and _get_ball().global_position.distance_to(before) > 0.5)
	_home.free()


## The same gesture on the glass, the same speed, on every screen.
func _check_force() -> void:
	var speeds: Array[float] = []
	for screen: Array in [[Vector2(390, 844), 1.0], [Vector2(360, 614), 3.0], [Vector2(300, 700), 1.0], [Vector2(932, 516), 2.63], [Vector2(1280, 800), 1.0]]:
		get_window().size = Vector2i(screen[0] * screen[1])
		GameScreen.density = screen[1]
		await _open(1)
		var from := get_viewport().get_visible_rect().size / 2.0
		await _touch(from, true)
		await _drag(from + Vector2(0.0, SLIDE_PX / GameScreen.get_phone_scale()))
		speeds.append(_get_ball().speed.length())
		await _touch(from, false)
		_home.free()
	_check("le même geste donne la même vitesse sur l'île (%s)" % [speeds], speeds.min() > 5.0 and speeds.max() / speeds.min() < 1.01)
	GameScreen.density = 1.0
	get_window().size = SIZES[2]


## Turned with a sheet open, then turned back.
func _check_turn() -> void:
	await _open(1)
	await _tap(_home.get_zone("atelier").get_center())
	await _wait(Home.MOVE_S + 0.05)
	var camera: HomeCamera = _home.get_node("Camera")
	var paper: Control = _home._sheet.get_node("Papier")
	var before := camera.get_view()
	var rect := paper.get_global_rect()
	get_window().size = Vector2i(932, 516)
	await _wait(0.1)
	var screen := get_viewport().get_visible_rect()
	_check("tourné, la feuille est à droite, entière (%s)" % paper.get_global_rect(), _home.place == "atelier" and paper.size.x == GameScreen.WIDTH and is_equal_approx(paper.get_global_rect().end.x, screen.end.x) and screen.grow(1.0).encloses(paper.get_global_rect()))
	_check("tourné, l'atelier est à gauche de la feuille", _home.get_zone("atelier").get_center().x < paper.global_position.x)
	get_window().size = SIZES[2]
	await _wait(0.1)
	_check("remis debout, tout est comme avant", camera.get_view().place.is_equal_approx(before.place) and camera.get_view().aside_px == 0.0 and paper.get_global_rect().is_equal_approx(rect))
	_home.free()


## Pushed over the bridge by the finger: the card opens half a second after the ball stops, the level does not begin, a push closes the card and the ball goes back over the bridge.
func _check_sent(stage: int) -> void:
	var title := "étape %d, envoyée au doigt" % stage
	await _open(stage)
	var camera: Camera3D = _home.get_node("Camera")
	var view := camera.global_transform
	await _flick(Vector2(180.0, 420.0), Vector2(18.0, -234.0))
	var rest_s := 0.0
	var wait_s := 0.0
	for i in 360:
		await get_tree().process_frame
		if _is_card_open():
			break
		wait_s += 1.0 / 60.0
		rest_s = rest_s + 1.0 / 60.0 if _get_places().find_islet(_get_flat()) and _get_ball().speed.length() < Home.REST_MPS else 0.0
	print("%s : la carte s'ouvre %.1f s après le geste" % [title, wait_s])
	_check("%s : la carte s'ouvre, %.2f s après l'arrêt" % [title, rest_s], _is_card_open() and absf(rest_s - Home.REST_S) < 0.05)
	await _wait(Home.MOVE_S + 0.1)
	var before := _get_ball().global_position
	_check("%s : on voit toujours l'île" % title, camera.global_transform.is_equal_approx(view))
	await _flick(Vector2(180.0, 200.0), Vector2(0.0, 26.0))
	_check("%s : repousser referme la carte" % title, _home.place == "" and not _home._sheet and _home.get_node("AccueilBoutons/Jouer").visible)
	await _wait(0.1)
	_check("%s : la boule bouge" % title, _get_ball().global_position.distance_to(before) > 0.05)
	await _wait(2.0)
	_check("%s : arrêtée encore sur l'îlot, la carte revient" % title, _is_card_open())
	for i in 3:
		await _flick(Vector2(180.0, 200.0), Vector2(18.0, 200.0))
		await _wait(0.6)
	await _wait(1.0)
	_check("%s : trois gestes la ramènent sur l'île, carte fermée" % title, _get_places().is_on_land(_get_flat()) and _home.place == "" and not _home.get_node("FeuilleNiveau").visible)
	_home.free()


## The ball that « Jouer » or a tap sent, or that rests on the islet: the finger and the other places still answer.
func _check_free(stage: int) -> void:
	var title := "étape %d, boule libre" % stage
	await _open(stage)
	await _tap(_home.get_node("AccueilBoutons/Jouer").get_global_rect().get_center())
	await _wait(0.5)
	_check("%s : elle roule vers l'îlot, sans carte" % title, _home.place == "ilot" and not _home._sheet)
	await _flick(Vector2(180.0, 300.0), Vector2(0.0, 200.0))
	var z := _get_ball().global_position.z
	await _wait(0.3)
	_check("%s : un glissé pendant l'envoi la reprend" % title, _home.place == "" and _get_ball().global_position.z > z)
	await _wait(2.0)
	_check("%s : et rien ne s'ouvre" % title, _home.place == "" and not _home.get_node("FeuilleNiveau").visible)
	await _tap(_home.get_zone("ilot").get_center())
	await _wait(_home._way_s + 0.1)
	_check("%s : toucher l'îlot l'y envoie, la carte est ouverte" % title, _is_card_open() and _home.is_still())
	await _tap(_home.get_zone("ilot").get_center())
	await _wait(0.1)
	_check("%s : le toucher encore ne change rien" % title, _is_card_open() and _home.is_still())
	await _tap(_home.get_zone("atelier").get_center())
	await _wait(Home.MOVE_S + 0.05)
	if not stage:
		_check("%s : l'atelier vide n'ouvre rien, la carte reste" % title, _is_card_open())
		_home.free()
		return
	_check("%s : l'atelier s'ouvre à la place de la carte" % title, _home.place == "atelier" and not _home.get_node("FeuilleNiveau").visible)
	await _tap(_home._sheet.get_node("Papier/Retour").get_global_rect().get_center())
	await _wait(0.1)
	_check("%s : « Retour », et la carte revient" % title, _is_card_open())
	_home.free()


## Fast from one end to the other, and out again: no card on the way.
func _check_crossed(stage: int) -> void:
	await _open(stage)
	var middle: Vector2 = HomePlaces.STAGES[stage].ilot
	_get_ball()._place = middle + Vector2(HomePlaces.BRIDGE_SIDE_M, 1.5)
	var was_opened := false
	var was_there := false
	for i in 8:
		_get_ball().push(Vector2(0.0, -60.0 if i % 2 == 0 else 60.0))
		await _wait(0.25)
		was_there = was_there or _get_ball().get_islet() == "ilot"
		was_opened = was_opened or _home.place != ""
	_check("étape %d : rouler sur l'îlot sans s'arrêter n'ouvre rien" % stage, was_there and not was_opened)
	_home.free()


## With the whole way, then with a tap that skips it.
func _check_level(is_skipped: bool) -> void:
	var title := "passé" if is_skipped else "roulé"
	await _open(1)
	var screen := get_viewport().get_visible_rect().size
	var sheet: Sheet = _home.get_node("FeuilleNiveau")
	if not is_skipped:
		await _wait(1.0)  # the level is built meanwhile
		_check("le niveau est prêt derrière l'accueil", _home.loader.is_ready)
	await _tap(_home.get_node("AccueilBoutons/Jouer").get_global_rect().get_center())
	var way_s := _home._way_s
	_check("%s : la boule roule 1 à 2 s (%.1f)" % [title, way_s], way_s >= 1.0 and way_s <= 2.0)
	await _wait(0.3)
	_check("%s : pas encore de carte" % title, not sheet.visible)
	if is_skipped:
		await _tap(screen / 2.0)
	await _wait(Home.MOVE_S + 0.05 if is_skipped else way_s - 0.2)
	var foot := _get_places().road.get_point_position(_get_places().road.point_count - 1)
	_check("%s : la boule est au pied du mât, la carte est montée" % title, sheet.visible and _home.is_still() and _get_ball().global_position.distance_to(foot + Vector3.UP * HomePlaces.BALL_RADIUS_ON_ISLET_M) < 0.05)
	await _tap(sheet.get_node("Papier/Principal").get_global_rect().get_center())
	await _wait(0.1)
	while get_tree().root.has_node(LoadingPassage.NAME):
		await get_tree().process_frame
	_check("%s : l'accueil est parti" % title, not is_instance_valid(_home))
	var game := get_child(get_child_count() - 1)
	var ball: RigidBody3D = game.get_node("Bille")
	_check("%s : le niveau est ouvert, au départ" % title, game.level.number == Home.LEVELS.ilot.number and ball.global_position.distance_to(game.level.start.place) < 0.1)
	_check("%s : la caméra du jeu montre la partie" % title, get_viewport().get_camera_3d() == game.get_node("Camera"))
	_check("%s : la boule choisie" % title, ball.get_node("Dessin").get_active_material(0) == Balls.get_look("jaune"))
	await _check_back(title, game)


## The mast, « Recommencer » in one tap, the mast again and « Retour ».
func _check_back(title: String, game: Node3D) -> void:
	var sheet: Sheet = game.get_node("Resultat")
	var memory: GameMemory = game.memory
	for button: String in ["Principal", "Retour"]:
		game._time_s = 30.0
		game._end()
		_check("%s : la feuille de fin est là, le chrono n'y est plus" % title, sheet.visible and not game.get_node("EcranJeu").visible)
		_check("%s : le temps à battre est celui d'avant" % title, (sheet._note.is_empty() if button == "Principal" else sheet._note[0] == Texts.read("finish_record")))
		await _wait(0.8)
		await _tap(sheet.get_node("Papier/" + button).get_global_rect().get_center())
		await _wait(0.1)
		if button == "Principal":
			_check("%s : un appui recommence" % title, is_instance_valid(game) and not sheet.visible and game.get_node("EcranJeu").visible and not game._is_finished)
	while get_tree().root.has_node(LoadingPassage.NAME):
		await get_tree().process_frame
	_check("%s : la partie est partie" % title, not is_instance_valid(game))
	var home: Home = get_child(get_child_count() - 1)
	_check("%s : l'île est revenue, avec la même mémoire" % title, home.memory == memory and home.place == "" and memory.best_times(Home.LEVELS.ilot.number).size() == 2)
	_check("%s : la caméra de l'île montre l'écran" % title, get_viewport().get_camera_3d() == home.get_node("Camera"))
	home.free()
