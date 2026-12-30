# The card of a level with its three tabs, in every state, then « Compte » behind the wheel, over the real home island. One screen each second, made-up players.
# TAILLES=360x614,932x476 python espace/artiste/regarder.py DOSSIER res://vitrines/m188.tscn 2.4 to 13.4, one each second
# Ends with what the finger does on the card: prints ECHEC when an answer is wrong. "doigt" alone: only that. "roue" alone: only the open wheel.
extends Node3D

const LEVEL := "Le jardin"
const FRIENDS := LevelCard.Tab.FRIENDS
const WORLD := LevelCard.Tab.WORLD

var _home: Home
var _card: LevelCard
var _told: Array = []
var _play := Rect2()


func _ready() -> void:
	_home = load("res://accueil/accueil.tscn").instantiate()
	_home.memory = GameMemory.new("user://m188_%d.json" % OS.get_process_id())
	for feat: String in ["arrivee", "minute"]:
		_home.memory.add_feat(feat)
	add_child(_home)
	_card = _home.get_node("FeuilleNiveau")
	_card.play_pressed.connect(func() -> void: _told.append("jouer"))
	_card.tab_opened.connect(func(tab: LevelCard.Tab) -> void: _told.append(tab))
	_card.sign_in_pressed.connect(func() -> void: _told.append("connecter"))
	_card.add_friend_pressed.connect(func() -> void: _told.append("ajouter"))
	_home._buttons.account_pressed.connect(func() -> void: _told.append("compte"))
	await _home.prepare()
	_home._go_to("ilot")
	_home._ball.roll_to_islet("ilot", 0.3)
	await _wait(1.5)  # the island opens its own card, and shuts the wheel
	var today := Time.get_date_string_from_system()
	var times: Array[Dictionary] = [{"time_s": 21.34, "day": today, "ball": "rouge"}, {"time_s": 22.8, "day": "2026-12-28", "ball": "jaune"}, {"time_s": 25.12, "day": "2025-09-22"}]
	var me := {"rank": 5, "name": "Bilou", "ball": "rouge", "time_s": 21.34, "me": true}
	var friends := [_row(1, "Nino", "agate", 19.87), _row(4, "Tornade", "ballon", 21.02), me]
	var far := me.duplicate()
	far.rank = 1204.0  # as read from the web
	var alone := me.duplicate()
	alone.rank = 1
	var screens: Array[Callable] = [
		func() -> void: _open(times, false),
		func() -> void: _open(times),
		_show.bind(FRIENDS, LevelCard.State.LIST, friends),
		_show.bind(WORLD, LevelCard.State.LIST, [_row(1, "WWWWWWWWWWWW", "galet", 616.02), _row(1203, "MAMMOUTH2026", "", 21.25), far]),
		_show.bind(FRIENDS, LevelCard.State.GUEST, []),
		_show.bind(WORLD, LevelCard.State.GUEST, []),
		_show.bind(FRIENDS, LevelCard.State.LOADING, []),
		_show.bind(FRIENDS, LevelCard.State.NO_FRIEND, [alone]),
		_show.bind(WORLD, LevelCard.State.NO_NETWORK, []),
		_show.bind(WORLD, LevelCard.State.NO_ANSWER, []),
		func() -> void:  # no time yet, then friends have some
			_card.put_away()
			_open([])
			await get_tree().create_timer(0.6).timeout
			_card.show_list(FRIENDS, LevelCard.State.LIST, friends.slice(0, 2)),
		func() -> void: _home._buttons._open_sound(true),
	]
	if "roue" in OS.get_cmdline_user_args():
		Accounts.are_shown = true
		screens[-1].call()
		return
	if "doigt" not in OS.get_cmdline_user_args():
		for i in screens.size():
			screens[i].call()
			await _wait(0.8)
			if i < screens.size() - 1:
				_check_play(i)
			await _wait(0.2)
	await _try_with_finger(times)
	DirAccess.remove_absolute("user://m188_%d.json" % OS.get_process_id())
	if "doigt" in OS.get_cmdline_user_args():
		get_tree().quit()


func _row(rank: int, name: String, ball: String, time_s: float) -> Dictionary:
	return {"rank": rank, "name": name, "ball": ball, "time_s": time_s, "me": false}


func _open(times: Array[Dictionary], is_shown := true) -> void:
	Accounts.are_shown = is_shown
	_card.show_level(LEVEL, times)


func _show(tab: LevelCard.Tab, state: LevelCard.State, rows: Array) -> void:
	_card.show_list(tab, state, rows)
	_card.show_tab(tab)


func _check_play(i: int) -> void:
	var place := _card._main.get_global_rect()
	if i == 0:
		_play = place
	print("ecran %d jouer %s carte %s%s" % [i, place, _card._paper.get_global_rect(), "" if place.is_equal_approx(_play) else " ECHEC jouer a bougé"])


func _try_with_finger(times: Array[Dictionary]) -> void:
	Accounts.are_shown = true
	_home._show_home()
	_home._buttons._open_sound(true)
	await _tap("Compte", _home._buttons._account.get_global_rect().get_center(), ["compte"])
	_home._buttons.close()
	_card.put_away()
	_open(times)
	await _wait(0.6)
	var corner := _card._paper.get_global_rect().position
	await _tap("Amis", _card._tabs[1].get_global_rect().get_center(), [FRIENDS])
	_card.show_list(FRIENDS, LevelCard.State.NO_FRIEND, [])
	await _tap("Ajouter un ami", _card._side_button.get_global_rect().get_center(), ["ajouter"])
	await _tap("Monde", _card._tabs[2].get_global_rect().get_center(), [WORLD])
	_card.show_list(WORLD, LevelCard.State.GUEST)
	await _tap("Se connecter", _card._side_button.get_global_rect().get_center(), ["connecter"])
	await _tap("le nom du niveau laisse passer", corner + Vector2(60, 195), ["bille", "bille"])
	await _tap("Toi", _card._tabs[0].get_global_rect().get_center(), [])
	await _tap("Jouer", _card._main.get_global_rect().get_center(), ["jouer"])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_told.append("bille")


func _tap(what: String, at: Vector2, expected: Array) -> void:
	_told.clear()
	for is_pressed: bool in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = get_viewport().get_screen_transform() * at
		touch.pressed = is_pressed
		Input.parse_input_event(touch)
		await _wait(0.05)
	print("%s %s : %s" % ["ok" if _told == expected else "ECHEC", what, _told])


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
