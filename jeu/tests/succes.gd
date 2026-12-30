# Each feat done in a game, and not done when it must not be; then those that the mast gives, and the one on the card.
# godot --headless --path jeu --fixed-fps 60 res://tests/succes.tscn
extends Node3D

const FLAT_M := 0.5  # the middle of a ball on the floor

## A straight road with a wall on the left, a border on the right, a gap of 60 m, then the mast.
const LEVEL := {
	"nom": "succes", "numero": 1,
	"chemins": [{"nom": "principal", "points": [
		{"en": [0, 0, 6], "largeur": 8, "gauche": "mur", "droite": "bordure", "chute": 6},
		{"nom": "depart", "en": [0, 0, 0], "role": "depart"},
		{"nom": "saut", "en": [0, 0, -60], "trou": true},
		{"nom": "reception", "en": [0, 0, -100]},
		{"nom": "arrivee", "en": [0, 0, -150], "role": "arrivee"},
		{"en": [0, 0, -162]},
	]}],
}

var _path := "user://test_succes_%d" % OS.get_process_id()
var _game: Node3D
var _ball: RigidBody3D
var _level: Level
var _flown_m := 0.0  # flat, from the last throw to the next floor or fall
var _has_fallen := false  # since the last throw
var _failures := PackedStringArray()


func _ready() -> void:
	await _open(1)
	await _check_finishes()
	await _check_mast()
	await _check_walls()
	await _check_flights()
	await _check_gifts()
	await _open(2)
	await _start()
	await _finish(30.0)
	_expect("un autre niveau que Le jardin, 30 s, sans tomber", [])
	_check("son temps est gardé sous son numéro", _game.memory.best_times(2).size() == 1 and _game.memory.best_times(1).is_empty())
	await _open(1, false)
	await _finish(30.0)
	_check("sans mémoire, comme dans le jeu publié : la partie finit, rien n'est gardé", _game._is_finished and _game.memory == null and _game._feats == null)
	for end: String in [".json", "_memoire.json"]:
		DirAccess.remove_absolute(_path + end)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check_finishes() -> void:
	await _start()
	await _wait(0.5)
	_expect("rien avant l'arrivée", [])
	await _finish(59.5)
	_expect("59,5 s sans tomber", ["minute", "sans_chute"])
	_check("le temps est gardé", _game.memory.best_times(1).size() == 1 and absf(_game.memory.best_times(1)[0].time_s - 59.5) < 0.5)
	await _start()
	await _finish(60.0)
	_expect("60 s sans tomber", ["sans_chute"])
	await _start()
	await _fall()
	await _finish(30.0)
	_expect("30 s avec une chute", ["minute"])
	await _start()
	await _fall()
	_game.get_node("EcranJeu").restart_pressed.emit()
	await _wait(0.1)
	await _finish(30.0)
	_expect("une chute, puis recommencer : la nouvelle partie est sans chute", ["minute", "sans_chute"])


func _check_mast() -> void:
	await _start()
	await _throw(Vector3(0, 3.0, -141), Vector3(0, 5, -14))
	_expect("le mât touché en plein saut", ["minute", "sans_chute", "mat_en_vol"])
	await _start()
	await _throw(Vector3(0, FLAT_M, -148), Vector3(0, 1.8, -8))
	_expect("le mât touché juste après avoir quitté le sol", ["minute", "sans_chute"])


func _check_walls() -> void:
	# From outside to the road, over the wall that is 4 to 4.6 m on the left.
	await _start()
	await _throw(Vector3(-6.5, 2.5, -20), Vector3(6, 1, 0))
	_expect("par-dessus le mur, puis sur le chemin", ["mur"])
	await _start()
	await _throw(Vector3(-2, 3.0, -20), Vector3(-8, 1, 0), 3.0)
	_check("  elle passe bien de l'autre côté, puis tombe", _flown_m > 3.5 and _has_fallen)
	_expect("par-dessus le mur, puis une chute", [])
	await _start()
	await _throw(Vector3(-2, 1.0, -20), Vector3(-6, 0, 0))
	_expect("contre le mur", [])
	await _start()
	await _throw(Vector3(-4.3, 3.0, -20), Vector3(5, 1, 0))
	_expect("posée au-dessus du mur, puis sur le chemin", [])
	await _start()
	await _throw(Vector3(6.5, 2.5, -20), Vector3(-6, 1, 0))
	_expect("par-dessus une simple bordure", [])


func _check_flights() -> void:
	await _start()
	await _throw(Vector3(0, FLAT_M, -58), Vector3(0, 28, -34), 4.6)
	_expect("un vol de %.1f m, retombée sur le chemin" % _flown_m, ["grand_vol"])
	_check("  il fait bien plus de 40 m, sans chute", _flown_m > 40.0 and not _has_fallen)
	await _start()
	await _throw(Vector3(0, FLAT_M, -10), Vector3(0, 11, -30), 3.0)
	_expect("un vol de %.1f m" % _flown_m, [])
	_check("  il fait entre 25 et 40 m, sans chute", _flown_m > 25.0 and _flown_m < 40.0 and not _has_fallen)
	await _start()
	await _throw(Vector3(0, FLAT_M, 4), Vector3(0, 11, -30), 1.7)
	var first_m := _flown_m
	await _throw(_ball.global_position, Vector3(0, 11, -26), 1.7)
	_expect("deux vols qui se suivent, %.1f puis %.1f m, ne s'ajoutent pas" % [first_m, _flown_m], [])
	_check("  ils font plus de 40 m à deux, sans chute", first_m + _flown_m > 40.0 and _game._feats._falls == 0)
	await _start()
	await _throw(Vector3(0, FLAT_M, -58), Vector3(12, 28, -34), 5.0)
	_expect("un vol de %.1f m qui finit en chute" % _flown_m, [])
	_check("  il fait bien plus de 40 m, avec une chute", _flown_m > 40.0 and _has_fallen)
	await _start()
	await _finish(70.0)
	_game.get_node("Resultat").restart_pressed.emit()
	await _wait(1.0)
	_expect("revenir du mât au départ n'est pas un vol", [])


## The memory after the finish: everything new, at once.
func _check_gifts() -> void:
	const FLIGHT := Vector3(0, 28, -34)
	await _start()
	await _throw(Vector3(0, FLAT_M, -58), FLIGHT, 4.6)
	_check("rien n'est donné pendant la course", _game._feats.done == ["grand_vol"] and _game.memory.feats.is_empty())
	_game.get_node("EcranJeu").restart_pressed.emit()
	await _wait(0.1)
	_check("ni pour une partie abandonnée", _game._feats.done.is_empty() and _game.memory.feats.is_empty())
	await _throw(Vector3(0, FLAT_M, -58), FLIGHT, 4.6)
	await _finish(70.0)
	_expect_gift("toute première arrivée, avec un grand vol et sans tomber : les trois", ["arrivee", "sans_chute", "grand_vol"], ["grand_vol", "sans_chute", "arrivee"])
	var today := {"level": 1, "day": Time.get_date_string_from_system()}
	_check("  chacun avec son niveau et son jour", _game.memory.feats.all(func(feat: String) -> bool: return _game.memory.feat_info(feat) == today))
	_check("  et encore là à la prochaine visite", GameMemory.new(_path + "_memoire.json").feats == _game.memory.feats)
	_game.get_node("Resultat").restart_pressed.emit()
	await _wait(0.1)
	await _finish(30.0)
	_expect_gift("la partie d'après, en 30 s : un seul nouveau", ["arrivee", "sans_chute", "grand_vol", "minute"], ["minute"])
	_game.get_node("Resultat").restart_pressed.emit()
	await _wait(0.1)
	await _finish(30.0)
	_expect_gift("plus rien de nouveau", ["arrivee", "sans_chute", "grand_vol", "minute"], [])
	await _start()
	await _throw(Vector3(-6.5, 2.5, -20), Vector3(6, 1, 0))
	await _throw(Vector3(0, FLAT_M, -58), FLIGHT, 4.6)
	await _throw(Vector3(0, 3.0, -141), Vector3(0, 5, -14))
	_expect_gift("tout réussi dans la même partie", Feats.ALL.keys(), ["grand_vol", "mat_en_vol", "mur", "sans_chute", "minute", "arrivee"])
	await _start(["arrivee"])
	await _throw(Vector3(0, FLAT_M, -58), FLIGHT, 4.6)
	await _fall()
	await _finish(70.0)
	_expect_gift("un grand vol, puis une chute ailleurs : il compte encore", ["arrivee", "grand_vol"], ["grand_vol"])


func _throw(place: Vector3, speed: Vector3, duration_s := 2.0) -> void:
	if place.distance_to(_ball.global_position) > 1.0:
		_game._feats._forget()  # moved by the test, not by the game
	_ball.go_to(place)
	_ball.linear_velocity = speed
	_flown_m = 0.0
	_has_fallen = false
	var falls: int = _game._feats._falls
	var is_down := false
	for tick in roundi(duration_s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
		_has_fallen = _has_fallen or _game._feats._falls > falls
		is_down = is_down or _has_fallen or (tick > 30 and _ball.get_floor_material() != "")
		if not is_down:
			var gap := _ball.global_position - place
			_flown_m = Vector2(gap.x, gap.z).length()


## A new game with a new memory, where the player already has these feats.
func _start(owned: Array[String] = []) -> void:
	DirAccess.remove_absolute(_path + "_memoire.json")
	_game.memory = GameMemory.new(_path + "_memoire.json")
	for feat in owned:
		_game.memory.add_feat(feat)
	_game._begin()
	await _wait(0.1)


## Rolls to the mast with the clock near this time.
func _finish(time_s: float) -> void:
	if _game._feats:
		_game._feats._forget()
	_ball.go_to(_level.finish.place + Vector3(0, 0, 3))
	_ball.linear_velocity = Vector3(0, 0, -8)
	_game._time_s = time_s
	await _wait(1.0)


func _fall() -> void:
	_ball.go_to(Vector3(8, FLAT_M, -10))
	await _wait(1.6)


func _open(number: int, has_memory := true) -> void:
	if _game:
		_game.free()
	var data := LEVEL.duplicate()
	data.numero = number
	var file := FileAccess.open(_path + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = _path + ".json"
	if has_memory:
		_game.memory = GameMemory.new(_path + "_memoire.json")
	add_child(_game)
	_ball = _game.get_node("Bille")
	_level = _game.level
	await _wait(0.1)


func _expect(what: String, feats: Array) -> void:
	var found: Array = _game._feats.done.duplicate()
	if _game._is_finished:
		feats.append("arrivee")
	found.sort()
	feats.sort()
	_check("%s : %s" % [what, ", ".join(found) if found else "rien"], found == feats)


func _expect_gift(what: String, feats: Array, shown: Array) -> void:
	var cards := _game.get_node("Resultat/HautsFaits").get_children().map(func(card: FeatCard) -> String: return card.feat)
	_check("%s : %s" % [what, ", ".join(_game.memory.feats)], _game.memory.feats == feats)
	_check("  les cartes : %s" % (", ".join(shown) if shown else "aucune"), cards == shown)


func _wait(duration_s: float) -> void:
	for tick in roundi(duration_s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)
