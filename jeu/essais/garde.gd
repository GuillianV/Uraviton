# The level is built once and kept: does the fourth game start like the first? In one program: island, game 1, then « Retour » in several ways, a new game each time, then « Recommencer ».
# The same recorded fingers are given to each game (memes_gestes.gd), and each way of the ball is compared with that of game 1, step by step.
# XDG_DATA_HOME=/tmp/x godot --headless --path jeu --fixed-fps 60 res://essais/garde.tscn -- quitte=arrivee,vol,chute,recommencer duree=40 [tard=1] [panne=relais]
#   quitte: how each game is left. arrivee: at the mast, by a tap. vol: in the air. chute: one step before the lawn. en_vol, en_chute: the same, by the button « Recommencer ». recommencer: the button of the end.
#   vol and chute call the game: no button of the player leads there.
#   tard: only the games after the first get their fingers that many steps later (1 is 8 ms): how far a difference of nothing goes. panne=relais: the last relay is kept on purpose, the check must ring.
extends "res://essais/memes_gestes.gd"

const SAME_M := 0.000001
const FAR_M := 0.01

var _first := PackedVector3Array()
var _start_look := {}
var _bad := 0


func _ready() -> void:
	_values.merge({"quitte": "arrivee,arrivee,arrivee,recommencer", "panne": ""})
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		_values[parts[0]] = parts[1]
	_values.par = "ile"
	get_window().size = Vector2i(390, 665)
	var gestures := _read()
	await get_tree().process_frame
	var late := _values.tard as String
	_values.tard = "0"
	var game := await _open_game()
	await _check_game("partie 1", game, gestures)
	_values.tard = late
	var number := 1
	for how: String in _values.quitte.split(","):
		number += 1
		game = await _leave(game, how)
		if _values.panne == "relais":
			game._back_place = game.level.relays[2].place
		await _check_game("partie %d, après %s" % [number, how], game, gestures)
	print("FIN %d problème(s)" % _bad)
	get_tree().quit(1 if _bad else 0)


func _leave(game: Node, how: String) -> Node:
	var level: Level = game.level
	var ball: RigidBody3D = game.get_node("Bille")
	if game._is_finished:
		game._begin()
	ball.go_to(level.relays[-1].place)  # a relay to forget
	await _wait(60)
	ball.push(Vector2(0, -60))
	await _wait(10)
	print("  avant de partir : ", JSON.stringify({"chrono": snappedf(game._time_s, 0.01), "relais_pris": game._back_place != game._start}))
	match how:
		"arrivee", "recommencer":
			ball.go_to(level.finish.place)
			await _wait(120)
			_tap(game.get_node("Resultat/Papier/Retour" if how == "arrivee" else "Resultat/Papier/Principal"))
		"vol", "en_vol":
			ball.global_position += Vector3.UP * 12.0
			ball.linear_velocity = Vector3(6, 6, -22)
			ball.angular_velocity = Vector3(30, 5, 9)
			await _wait(20)
		"chute", "en_chute":
			ball.global_position = _find_lawn_beside(level) + Vector3.UP * 6.0
			ball.linear_velocity = Vector3(4, -4, 4)
			var falls := 0
			while not level.is_in_lawn(ball.global_position + ball.linear_velocity / 60.0) and falls < 600:
				falls += 1
				await get_tree().physics_frame
	print("  au départ : ", JSON.stringify({"y": snappedf(ball.global_position.y, 0.01), "vitesse": snappedf(ball.linear_velocity.length(), 0.01), "chrono": snappedf(game._time_s, 0.01), "fini": game._is_finished}))
	if how in ["vol", "chute"]:
		game._open_home.call_deferred()
	elif how in ["en_vol", "en_chute"]:
		_tap(game.get_node("EcranJeu/Recommencer"))
	if how in ["recommencer", "en_vol", "en_chute"]:
		return game
	await _wait(60)
	return await _open_from_home()


func _find_lawn_beside(level: Level) -> Vector3:
	for side_m in range(8, 60):
		var place: Vector3 = level.relays[-1].place + Vector3.RIGHT * side_m
		var hit := level._lawn.intersect_segment(place + Vector3.UP * 60.0, place + Vector3.DOWN * 60.0)
		if hit:
			return hit.position + Vector3.UP
	return Vector3.INF


## Before the first finger, then the whole way.
func _check_game(name_: String, game: Node, gestures: Array[Array]) -> void:
	var ball: RigidBody3D = game.get_node("Bille")
	var look := {}
	for tick in 60:
		look = {"chrono": game._time_s, "parti": game._is_running, "fini": game._is_finished, "relais_oublie": game._back_place == game._start and game._start == game.level.start.place,
			"cap": game._back_heading, "drapeau": game._finish._flag.position.y, "feuille": game.get_node("Resultat").visible, "chutes": game._feats._falls if game._feats else -1,
			"niveaux": get_tree().root.find_children("*", "Level", true, false).size(), "mats": game.get_children().filter(func(child: Node) -> bool: return child.has_method("raise_flag")).size(),
			"billes": get_tree().get_nodes_in_group("bille").size(), "decor": _sum_up(game.level)}
		var away_m: float = Vector2(ball.global_position.x - game._start.x, ball.global_position.z - game._start.z).length()
		_expect(away_m < 0.001 and ball.linear_velocity.length() < 0.1 and absf(ball.global_position.y - game._start.y) < 0.01, "%s : pas %d, à %.5f m du départ, %.4f m/s" % [name_, tick, away_m, ball.linear_velocity.length()])
		if _start_look.is_empty():
			_start_look = look
		for key: String in look:
			_expect(look[key] == _start_look[key], "%s : %s vaut %s, la première fois %s" % [name_, key, look[key], _start_look[key]])
		if _bad > 5:
			break
		await get_tree().physics_frame
	var way := PackedVector3Array()
	await _play_and_keep(game, gestures, way)
	var told := {"partie": name_, "depart": look, "fini": game._is_finished, "chrono": snappedf(game._time_s, 0.001), "pas": way.size()}
	if _first.is_empty():
		_first = way
	else:
		told.merge(_compare(way))
	print(JSON.stringify(told))


func _play_and_keep(game: Node, gestures: Array[Array], way: PackedVector3Array) -> void:
	var file := "user://chemin.bin"
	var out := FileAccess.open(file, FileAccess.WRITE)
	await _play(game, gestures, out)
	out.close()
	var numbers := FileAccess.get_file_as_bytes(file).to_float32_array()
	for i in range(0, numbers.size(), 3):
		way.append(Vector3(numbers[i], numbers[i + 1], numbers[i + 2]))


func _compare(way: PackedVector3Array) -> Dictionary:
	var told := {"premier_ecart_s": null, "ecart_1_cm_s": null, "ecart_max_m": 0.0}
	for i in mini(way.size(), _first.size()):
		var away_m := way[i].distance_to(_first[i])
		if away_m > SAME_M and told.premier_ecart_s == null:
			told.premier_ecart_s = snappedf(i / TICKS_PER_S, 0.01)
		if away_m > FAR_M and told.ecart_1_cm_s == null:
			told.ecart_1_cm_s = snappedf(i / TICKS_PER_S, 0.01)
		told.ecart_max_m = maxf(told.ecart_max_m, away_m)
	return told


func _expect(is_true: bool, rule: String) -> void:
	if not is_true:
		_bad += 1
		if _bad <= 12:
			print("NON : ", rule)


## Where all that is in the level stands, in one number.
func _sum_up(level: Level) -> int:
	var places := []
	for part: Node3D in level.find_children("*", "Node3D", true, false):
		places.append(part.global_transform)
		places.append(part.visible)
	return hash(places)
