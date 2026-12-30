# The recorded fingers of the user, given again as real touches (Input.parse_input_event), and the place of the ball at each physics step: to compare two versions of the game, or the ways into it.
# godot --headless --path jeu --fixed-fps 60 res://essais/memes_gestes.tscn -- session=fdb364f1ffd8ae3e par=partie|recommencer|ile|retour sortie=/tmp/a.bin
#   partie: principal.tscn alone. ile: through the home island, by taps. retour: the same, after a first game and « Retour ». Two files that are equal (cmp): the same way, to the last bit.
#   Side effect: decale: metres, moves the ball aside before the first finger: how far a difference of nothing goes. tard: steps, all the gestures later (1 is 8 ms). duree: seconds of play. taille: of the window.
#   ile and retour write user://memoire.json; give a XDG_DATA_HOME of their own.
extends Node

const FIRST_GESTURES := 60  # of the game before « Retour »; then the ball is put at the mast
const TICKS_PER_S := 120.0
const GESTURE_SIZE := 7

var _values := {"session": "fdb364f1ffd8ae3e", "trace": "/avis/traces.jsonl", "par": "partie", "sortie": "/tmp/gestes.bin", "repos": "120", "decale": "0", "tard": "0", "duree": "120", "taille": "390x665"}  # repos: steps before the first finger; the ball must not move


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		_values[parts[0]] = parts[1]
	var sides: PackedStringArray = _values.taille.split("x")
	get_window().size = Vector2i(int(sides[0]), int(sides[1]))
	var gestures := _read()
	await get_tree().process_frame
	var game := await _open_game()
	if _values.par in ["retour", "recommencer"]:
		await _play(game, gestures.slice(0, FIRST_GESTURES), null)
		game.get_node("Bille").go_to(game.level.finish.place)
		await _wait(120)
		if _values.par == "retour":
			_tap(game.get_node("Resultat/Papier/Retour"))
			await _wait(60)
			game = await _open_from_home()
		else:
			game._begin()
	var out := FileAccess.open(_values.sortie, FileAccess.WRITE)
	await _play(game, gestures, out)
	print("FIN ", JSON.stringify({"par": _values.par, "session": _values.session, "fini": game._is_finished, "chrono": snappedf(game._time_s, 0.01), "pas": out.get_length() / 12}))
	get_tree().quit(0)


func _read() -> Array[Array]:
	var gestures: Array[Array] = []
	var file := FileAccess.open(_values.trace, FileAccess.READ)
	while not file.eof_reached():
		var text := file.get_line()
		if not _values.session in text:
			continue
		var values: Variant = JSON.parse_string(text).gestes
		if values is String:
			values = JSON.parse_string(values)
		for i in range(0, values.size(), GESTURE_SIZE):
			gestures.append(values.slice(i, i + GESTURE_SIZE))
	return gestures


func _open_game() -> Node:
	if _values.par in ["ile", "retour"]:
		_show(load("res://accueil/accueil.tscn").instantiate())
		return await _open_from_home()
	var game: Node = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	_show(game)
	return game


func _show(scene: Node) -> void:
	get_tree().root.add_child(scene)
	get_tree().current_scene = scene


func _open_from_home() -> Node:
	var home := get_tree().current_scene
	while not home.loader.is_ready or not home.is_still():
		await get_tree().process_frame
	_tap(home.get_node("AccueilBoutons/Jouer"))
	await _wait(360)
	_tap(home.get_node("FeuilleNiveau/Papier/Principal"))
	await _wait(2)
	while get_tree().root.has_node(LoadingPassage.NAME):
		await get_tree().process_frame
	return get_tree().current_scene


func _play(game: Node, gestures: Array[Array], out: FileAccess) -> void:
	var ball: RigidBody3D = game.get_node("Bille")
	await _wait(int(_values.repos))
	ball.global_position.x += float(_values.decale)
	print("REPOS ", JSON.stringify({"chrono": game._time_s, "vitesse": ball.linear_velocity.length(), "parti": game._is_running, "dort": ball.sleeping, "contacts": PhysicsServer3D.body_get_direct_state(ball.get_rid()).get_contact_count(), "x": ball.global_position.x * 1e9, "y": (ball.global_position.y - 0.5) * 1e6}))
	var next := 0
	for tick in int(_values.duree) * int(TICKS_PER_S):
		while next < gestures.size() and gestures[next][0] * TICKS_PER_S + int(_values.tard) <= tick:
			_give(gestures[next])
			next += 1
		await get_tree().physics_frame
		if out:
			for value: float in [ball.global_position.x, ball.global_position.y, ball.global_position.z]:
				out.store_float(value)
		if game._is_finished or next == gestures.size() and ball.linear_velocity.length() < 0.01:
			return


func _give(gesture: Array) -> void:
	var at := Vector2(gesture[3], gesture[4])
	if gesture[1] != 0:
		_touch(at, gesture[1] == 1, int(gesture[2]))
		return
	var drag := InputEventScreenDrag.new()
	drag.index = int(gesture[2])
	drag.position = at
	drag.relative = Vector2(gesture[5], gesture[6])
	_send(drag)


func _tap(button: Control) -> void:
	var at := button.get_global_rect().get_center()
	_touch(at, true, 0)
	_touch(at, false, 0)


func _touch(at: Vector2, is_pressed: bool, finger: int) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = is_pressed
	_send(touch)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait(ticks: int) -> void:
	for _tick in ticks:
		await get_tree().physics_frame
