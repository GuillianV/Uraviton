# The small card of a level, the loading screen and the texts with the name of the balls, over the real home island. One screen each second.
# Pictures: TAILLES=390x844,390x665,360x614 python espace/artiste/regarder.py DOSSIER res://vitrines/attente.tscn 0.9,1.9,2.9 [de=N: starts at screen N, 8 in all]
# doigt: checks instead what the finger does on them and around them, and the texts with other words. Ends alone, with 1 when an answer is wrong.
extends Node3D

const LEVEL := "Le jardin"
const SHORT_SCREEN := 665.0

var _told: Array[String] = []
var _is_wrong := false
var _screen := Vector2.ZERO
var _home: Home
var _card: Sheet = load("res://interface/carte_niveau.tscn").instantiate()
var _loading: CanvasLayer = load("res://interface/chargement.tscn").instantiate()


func _ready() -> void:
	_screen = get_viewport().get_visible_rect().size
	_home = load("res://accueil/accueil.tscn").instantiate()
	_home.memory = GameMemory.new("user://attente_%d.json" % OS.get_process_id())
	for feat: String in ["arrivee", "minute", "sans_chute", "mat_en_vol", "mur", "grand_vol"]:
		_home.memory.add_feat(feat)
	add_child(_home)
	_home.add_child(_card)
	_home._sheets["ilot"] = _card
	add_child(_loading)
	_card.play_pressed.connect(func() -> void: _told.append("jouer"))
	_loading.shown.connect(func() -> void: _told.append("visible"))
	var from := 0
	for argument in OS.get_cmdline_user_args():
		if argument == "doigt":
			await _try_with_finger()
			return
		if argument.begins_with("de="):
			from = argument.trim_prefix("de=").to_int()
	var screens := _get_screens()
	for i in range(from, screens.size()):
		screens[i].call()
		await _wait(1.0)


func _exit_tree() -> void:
	DirAccess.remove_absolute("user://attente_%d.json" % OS.get_process_id())


func _get_screens() -> Array[Callable]:
	return [
		_show_card.bind([]),
		_show_card.bind([52.4]),
		_show_card.bind([18.12, 19.9, 58.88]),
		_show_card.bind([628.8, 688.8, 3599.8]),  # as wide as a time can be
		_loading.open.bind(LEVEL),
		_loading.open.bind("Ton île", "pasteque"),
		func() -> void:
			_loading.close()
			_card.close()
			_go("atelier")
			await _wait(0.6)
			_home._sheet._show_ball("bleue"),
		func() -> void: _home._sheet._choose(),
	]


func _go(place: String) -> void:
	_home._sheet = null
	_home._go_to(place)
	if place == "ilot":
		_home._ball.roll_to_islet(place, 0.3)


func _show_card(list: Array) -> void:
	if _home.place != "ilot":
		_go("ilot")
		await get_tree().process_frame
	var times: Array[Dictionary] = []
	for time_s: float in list:
		times.append({"time_s": time_s, "day": "2026-12-29"})
	_card.show_level(LEVEL, times)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_told.append("bille %s" % ("touche" if event.pressed else "lâche"))


func _try_with_finger() -> void:
	const FREE: Array[String] = ["bille touche", "bille lâche"]
	_show_card([18.12, 19.9, 58.88])
	await _wait(1.0)
	_check("sur le petit téléphone, la carte laisse voir plus de quatre cinquièmes de l'écran", _card.height < 0.2 * SHORT_SCREEN)
	await _tap("juste au-dessus de la carte", Vector2(200, _screen.y - _card.height - 3), FREE)
	await _tap("sous la carte", Vector2(200, _screen.y - 6), FREE)
	await _tap("à gauche de la carte", Vector2(5, _screen.y - 60), FREE)
	await _tap("sur le nom", Vector2(60, _screen.y - 90), [])
	await _tap("Jouer, deux fois", Vector2(314, _screen.y - 66), ["jouer"], 2)
	_card.close()
	await _wait(0.3)
	_check("la carte est partie", not _card.visible)
	await _tap("là où était la carte", Vector2(60, _screen.y - 90), FREE)

	_told.clear()
	_loading.open(LEVEL)
	_check("chargement : ouvert à l'appel", _loading.visible)
	await _wait(0.3)
	_check("chargement : dit qu'il est visible %s" % [_told], Array(_told) == ["visible"])
	await _tap("chargement : rien ne passe", Vector2(200, 300), [], 2)
	OS.delay_msec(1500)  # the game freezes
	var asked_ms := Time.get_ticks_msec()
	_loading.close()
	await _tap("chargement : le doigt joue dès close()", Vector2(200, 300), FREE)
	while _loading.visible:
		await get_tree().process_frame
	var gone_ms := Time.get_ticks_msec() - asked_ms
	_check("chargement : parti en %d ms" % gone_ms, gone_ms >= 200 and gone_ms <= 330)
	_loading.open(LEVEL)
	_loading.close()
	_loading.open(LEVEL)
	await _wait(0.6)
	_check("chargement : rouvert pendant qu'il part, il reste", _loading.visible and _loading.get_node("Image").modulate.a == 1.0)
	_told.clear()
	_touch(Vector2(200, 300), true)
	_loading.close()
	await _wait(0.1)
	_touch(Vector2(200, 300), false)
	await _wait(0.5)
	_check("chargement : fermé", not _loading.visible)
	_told.clear()
	_touch(Vector2(200, 300), true)
	await _wait(0.05)
	_loading.open(LEVEL)
	_touch(Vector2(200, 300), false)
	await _wait(0.05)
	_check("chargement : un doigt déjà posé peut se lever", "bille lâche" in _told)

	const TEXT := "Choisir {ce} {mot}, {ton} {mot}, {un} {mot}, tes {mots}, Bleu{e}"
	for line: Array in [
		[{"one": "Uravi", "many": "Uravis", "is_feminine": false}, "Choisir cet Uravi, ton Uravi, un Uravi, tes Uravis, Bleu"],
		[{"one": "boule", "many": "boules", "is_feminine": true}, "Choisir cette boule, ta boule, une boule, tes boules, Bleue"],
		[{"one": "galet", "many": "galets", "is_feminine": false}, "Choisir ce galet, ton galet, un galet, tes galets, Bleu"],
		[{"one": "étoile", "many": "étoiles", "is_feminine": true}, "Choisir cette étoile, ton étoile, une étoile, tes étoiles, Bleue"],
	]:
		_check(line[1], BallWord.fill_with(TEXT, line[0]) == line[1])
	print("ATTENTE ", "ÉCHEC" if _is_wrong else "tout répond")
	get_tree().quit(1 if _is_wrong else 0)


func _tap(what: String, at: Vector2, wanted: Array, count := 1) -> void:
	_told.clear()
	for i in count:
		for is_pressed in [true, false]:
			_touch(at, is_pressed)
			await _wait(0.05)
	_check("%s : %s" % [what, _told], Array(_told) == wanted)


func _touch(at: Vector2, is_pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = is_pressed
	Input.parse_input_event(touch.xformed_by(get_window().get_final_transform()))


func _check(what: String, is_right: bool) -> void:
	print("ok   " if is_right else "FAUX ", what)
	_is_wrong = _is_wrong or not is_right


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
