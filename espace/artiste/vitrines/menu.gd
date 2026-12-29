# Every screen of the menu, one each second, over the real level (the island of the menu does not exist yet).
# Pictures: TAILLES=390x844,390x665,360x640 python espace/artiste/regarder.py DOSSIER res://vitrines/menu.tscn 0.8,1.8,2.8 [de=N: starts at screen N]
# doigt: a finger goes through the menu instead, each answer is checked. Ends alone, with 1 when an answer is wrong.
extends Node3D

const ALL_BALLS: Array[String] = ["rouge", "jaune", "bleue", "pasteque", "ballon", "agate", "galet"]
const ALL_FEATS: Array[String] = ["arrivee", "minute", "sans_chute", "mat_en_vol", "mur", "grand_vol"]
const LEVEL := "Le jardin"

var _told: Array[String] = []
var _is_wrong := false
var _screen := Vector2.ZERO

@onready var _home: CanvasLayer = $AccueilBoutons
@onready var _level: Sheet = $FeuilleNiveau
@onready var _workshop: Sheet = $FeuilleAtelier
@onready var _tree: Sheet = $FeuilleArbre
@onready var _end: Sheet = $FeuilleFin


func _ready() -> void:
	_screen = get_viewport().get_visible_rect().size
	$Principal/EcranJeu.hide()
	$Principal.set_physics_process(false)
	for part: Node in [_home, _level, _workshop, _tree, _end]:
		for told in ["play_pressed", "skip_pressed", "back_pressed", "restart_pressed", "next_pressed"]:
			if part.has_signal(told):
				part.connect(told, func() -> void: _told.append(told))
	_workshop.ball_shown.connect(func(id: String) -> void: _told.append("montre " + id))
	_workshop.ball_chosen.connect(func(id: String) -> void: _told.append("prend " + id))
	var from := 0
	for argument in OS.get_cmdline_user_args():
		if argument == "doigt":
			_try_with_finger()
			return
		if argument.begins_with("de="):
			from = argument.trim_prefix("de=").to_int()
	var screens := _get_screens()
	for i in range(from, screens.size()):
		for part: Node in [_home, _level, _workshop, _tree, _end]:
			part.close()
			part.hide()
		_home.show()
		screens[i].call()
		await _wait(1.0)


func _get_screens() -> Array[Callable]:
	return [
		_show_home.bind(0),
		func() -> void:
			_show_home(1)
			_home._open_sound(true),
		_home.show_skip,
		_level.show_level.bind(LEVEL, _make_times([])),
		_level.show_level.bind(LEVEL, _make_times([[52.4, 0]])),
		_level.show_level.bind(LEVEL, _make_times([[52.4, 0], [53.1, 1], [71.7, 40]])),
		_workshop.show_balls.bind(ALL_BALLS.slice(0, 1), "rouge"),
		func() -> void:
			_workshop.show_balls(ALL_BALLS, "rouge")
			_workshop._show_ball("pasteque"),
		_tree.show_feats.bind(ALL_FEATS.slice(0, 0)),
		_tree.show_feats.bind(ALL_FEATS),
		_end.show_result.bind(51.8, 52.4),
		_end.show_result.bind(63.0, 52.4, true),
		_end.show_result.bind(51.8, 0.0),
		func() -> void:
			_show_home(1)
			_home._mute(true)
			_home._open_sound(true),
		func() -> void:  # a finger stays on the main button
			_workshop.show_balls(ALL_BALLS, "rouge")
			_workshop._show_ball("galet")
			await _wait(0.5)
			_touch(Vector2(270, _screen.y - 69), true),
	]


func _show_home(stage: int) -> void:
	_home.show_home(LEVEL)
	_home.show_place("ilot", Vector2(155, 0.29 * _screen.y), stage)
	_home.show_place("atelier", Vector2(30, 0.47 * _screen.y), stage)  # too near the side on purpose: the name must stay in the screen
	_home.show_place("arbre", Vector2(312, 0.45 * _screen.y), stage)


func _make_times(list: Array) -> Array[Dictionary]:
	var times: Array[Dictionary] = []
	for line: Array in list:
		var day := Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_datetime_string(Time.get_date_string_from_system())) - line[1] * 86400)
		times.append({"time_s": line[0], "day": day})
	return times


func _try_with_finger() -> void:
	var back := Vector2(53, _screen.y - 70)
	var main := Vector2(270, _screen.y - 69)
	_home.show_home(LEVEL)
	await _tap("Jouer, deux fois", Vector2(60, _screen.y - 50), ["play_pressed"], 2)
	_home.show_skip()
	await _tap("passer, en haut", Vector2(200, 200), ["skip_pressed"], 2)
	_home.show_home(LEVEL)
	await _tap("la roue", Vector2(38, 38), [])
	_check("la pastille du son est ouverte", $AccueilBoutons/Son.visible)
	var was_mute := AudioServer.is_bus_mute(0)
	await _tap("le son", Vector2(150, 38), [])
	_check("le son a changé", AudioServer.is_bus_mute(0) != was_mute)
	await _tap("le son, encore", Vector2(150, 38), [])
	_check("le son est revenu", AudioServer.is_bus_mute(0) == was_mute)
	_home.close()
	_level.show_level(LEVEL, _make_times([]))
	await _wait(0.5)
	await _tap("feuille du niveau, Jouer deux fois", main, ["play_pressed"], 2)
	_level.close()
	await _wait(0.3)
	_check("la feuille est partie", not _level.visible)
	_level.show_level(LEVEL, _make_times([[52.4, 0], [53.1, 1]]))
	await _wait(0.5)
	await _tap("Retour, sur son mot", Vector2(53, _screen.y - 20), ["back_pressed"])
	_level.close()
	await _wait(0.3)
	_workshop.show_balls(ALL_BALLS, "rouge")
	await _wait(0.5)
	var balls: Control = $FeuilleAtelier/Papier/Boules
	await _tap("sa boule, déjà prise", main, [])
	await _tap("le galet", balls.global_position + Vector2(220, 130), ["montre galet"])
	await _tap("la pastèque", balls.global_position + Vector2(310, 36), ["montre pasteque"])
	await _tap("prendre, deux fois", main, ["prend pasteque"], 2)
	await _tap("Retour", back, ["back_pressed"], 2)
	_workshop.close()
	await _wait(0.3)
	_tree.show_feats(ALL_FEATS)
	await _wait(0.5)
	await _tap("l'arbre, Retour", back, ["back_pressed"])
	_tree.close()
	await _wait(0.3)
	_end.show_result(51.8, 52.4)
	await _wait(0.2)
	await _tap("fin, trop tôt", main, [])
	await _wait(0.5)
	await _tap("Recommencer", main, ["restart_pressed"], 2)
	_end.close()
	_end.show_result(51.8, 52.4, true)
	await _wait(0.7)
	await _tap("6 : Recommencer", Vector2(143, _screen.y - 70), ["restart_pressed"])
	_end.close()
	_end.show_result(51.8, 52.4, true)
	await _wait(0.7)
	await _tap("6 : Niveau suivant", main, ["next_pressed"])
	var write_day: Callable = _level.write_day
	for line: Array in [["2026-12-29", "2026-12-29", "aujourd’hui"], ["2026-12-31", "2027-01-01", "hier"], ["2026-03-01", "2026-12-29", "1er mars"], ["2025-08-14", "2026-12-29", "14 août 2025"], ["2027-01-02", "2026-12-29", "2 janvier 2027"], ["", "2026-12-29", ""], ["a-b-c", "2026-12-29", ""]]:
		_check("jour « %s »" % line[0], write_day.call(line[0], line[1]) == line[2])
	var compare: Callable = _end.compare
	for line: Array in [[51.8, 52.4, ["Nouveau record", "0,6 s de mieux"]], [52.41, 52.47, ["Nouveau record", "de justesse"]], [52.4, 52.4, ["Ton record", "0:52,4"]], [60.0, 52.4, ["Ton record", "0:52,4"]], [60.0, 0.0, ["Ton premier temps"]]]:
		_check("écart %s, record %s" % [line[0], line[1]], Array(compare.call(line[0], line[1])) == line[2])
	_end.show_result(20.0999, 0.0)
	_check("20,0999 : le même temps qu'au record", $FeuilleFin/Papier/Temps._written == "0:20,1")
	print("MENU ", "ÉCHEC" if _is_wrong else "tout répond")
	get_tree().quit(1 if _is_wrong else 0)


func _tap(what: String, place: Vector2, wanted: Array, count := 1) -> void:
	_told.clear()
	for i in count:
		for is_pressed in [true, false]:
			_touch(place, is_pressed)
			await _wait(0.05)
	_check("%s : %s" % [what, _told], Array(_told) == wanted)


func _touch(place: Vector2, is_pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = place
	touch.pressed = is_pressed
	Input.parse_input_event(touch.xformed_by(get_window().get_final_transform()))


func _check(what: String, is_right: bool) -> void:
	print("ok   " if is_right else "FAUX ", what)
	_is_wrong = _is_wrong or not is_right


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
