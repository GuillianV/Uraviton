# A whole game on the example: the clock, a fall, a relay, the finish at any speed and from any side, and starting again.
# godot --headless --path jeu --fixed-fps 60 res://tests/partie.tscn
extends Node3D

const EXAMPLE := "res://parcours/exemple.json"
const PLACE_M := 0.05
const STILL_MPS := 0.05
const BEFORE_LINE_M := 0.5
## Speed, way (degrees to the right of the road), side (part of the half width), height above the floor, at the line.
const ARRIVALS := [
	[2.0, 0.0, 0.0, 0.0], [8.0, 0.0, 0.0, 0.0], [16.0, 0.0, 0.0, 0.0], [16.0, 0.0, 0.9, 0.0], [16.0, 25.0, 0.8, 0.0], [16.0, -60.0, 0.0, 0.0], [16.0, 0.0, 0.0, 2.0],
]

var _game: Node3D
var _ball: RigidBody3D
var _camera: Camera3D
var _level: Level
var _journal := JournalReader.new()
var _failures := PackedStringArray()


## Reads what the game says to the page: off the browser, the journal prints it.
class JournalReader extends Logger:
	var lines: Array[Dictionary] = []

	func _log_message(message: String, _is_error: bool) -> void:
		if message.begins_with("JOURNAL "):
			lines.append(JSON.parse_string(message.trim_prefix("JOURNAL ")))

	func count(kind: String) -> int:
		return lines.filter(func(line: Dictionary) -> bool: return line.kind == kind).size()

	func get_last(kind: String) -> Dictionary:
		return lines.filter(func(line: Dictionary) -> bool: return line.kind == kind).back()


func _ready() -> void:
	OS.add_logger(_journal)
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = EXAMPLE
	add_child(_game)
	_ball = _game.get_node("Bille")
	_camera = _game.get_node("Camera")
	_level = _game.level
	await _check_clock()
	await _check_falls()
	await _check_restart_while_playing()
	for arrival: Array in ARRIVALS:
		await _check_arrival(arrival)
	OS.remove_logger(_journal)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check_clock() -> void:
	await _wait(1.0)
	_check("un « debut » au lancement", _journal.count("debut") == 1)
	_check("le chrono attend la première poussée", _read_clock() == "0:00,0")
	_ball.push(Vector2(0, -60))
	await _wait(1.05)
	_check("il part à la première poussée : %s après 1,05 s" % _read_clock(), _read_clock() == "0:01,0")


func _check_falls() -> void:
	var before := _read_seconds()
	await _fall_from(_level.start)
	_check("une chute avant les relais ramène au départ, arrêtée", _is_waiting_at(_level.start))
	var relay := _level.relays[0]
	_ball.go_to(relay.place - relay.way * 2.0)
	_ball.linear_velocity = relay.way * 6.0
	await _wait(0.6)
	await _fall_from(relay)
	_check("une chute après un relais ramène à ce relais, arrêtée, la caméra vers la suite", _is_waiting_at(relay))
	_check("deux chutes, deux « chute »", _journal.count("chute") == 2)
	_check("le chrono continue pendant les chutes", _read_seconds() > before + 3.0)


func _check_restart_while_playing() -> void:
	_game.get_node("EcranJeu").restart_pressed.emit()
	await _wait(0.5)
	_check("recommencer en jeu : au départ, arrêtée", _is_waiting_at(_level.start))
	_check("recommencer en jeu : chrono à 0", _read_clock() == "0:00,0")
	_check("recommencer en jeu : un « abandon » et un « debut »", _journal.count("abandon") == 1 and _journal.count("debut") == 2)
	await _fall_from(_level.start)
	_check("recommencer oublie le relais", _is_waiting_at(_level.start))


## The finger goes on pushing after the line, and the ball stays on the floor all the same.
func _check_arrival(arrival: Array) -> void:
	var title := "%.0f m/s, %.0f°, côté %.1f, à %.0f m de haut" % arrival
	var done := _journal.count("reussite")
	var falls := _journal.count("chute")
	var begun := _journal.count("debut")
	var given_up := _journal.count("abandon")
	var finish := _level.finish
	var right: Vector3 = finish.way.cross(Vector3.UP)
	var way: Vector3 = finish.way.rotated(Vector3.UP, -deg_to_rad(arrival[1]))
	_ball.push(Vector2(0, -10))
	await _wait(0.5)
	_ball.go_to(finish.place + right * finish.half_m * arrival[2] + Vector3.UP * arrival[3] - way * BEFORE_LINE_M)
	_camera.place_behind(finish.heading)
	_ball.linear_velocity = way * arrival[0]
	var farthest := 0.0
	var widest := 0.0
	var clock := ""
	for tick in 4 * Engine.physics_ticks_per_second:
		_ball.push(Vector2(2, -8))
		await get_tree().physics_frame
		var gap: Vector3 = _ball.global_position - finish.place
		farthest = maxf(farthest, gap.dot(finish.way))
		widest = maxf(widest, absf(gap.dot(right)))
		if not clock and _journal.count("reussite") > done:
			clock = _read_clock()
	print("MESURE %s : arrêt à %.2f m de la ligne sur %.0f, %.2f m du milieu au plus sur %.1f" % [title, farthest, finish.court_m, widest, finish.half_m])
	_check("%s : la bille reste sur le sol, arrêtée" % title, absf(_ball.global_position.y - finish.place.y) < PLACE_M and _ball.linear_velocity.length() < STILL_MPS)
	_check("%s : une « reussite », pas de chute" % title, _journal.count("reussite") == done + 1 and _journal.count("chute") == falls)
	_check("%s : le chrono est arrêté" % title, clock != "" and _read_clock() == clock)
	_check("%s : la durée écrite est celle du chrono" % title, TimeDigits.write(_journal.get_last("reussite").duree + 0.005) == clock or TimeDigits.write(_journal.get_last("reussite").duree - 0.005) == clock)
	_check("%s : le résultat montre ce temps" % title, _game.get_node("Resultat").visible and _game.get_node("Resultat/Feuille/Temps")._written == clock)
	_check("%s : les boutons du jeu sont cachés" % title, not _game.get_node("EcranJeu").visible and not _game.get_node("Panneau").visible)
	_game.get_node("Resultat").restart_pressed.emit()
	await _wait(0.5)
	_check("%s : recommencer ramène au départ, chrono à 0" % title, _is_waiting_at(_level.start) and _read_clock() == "0:00,0")
	_check("%s : les boutons reviennent" % title, not _game.get_node("Resultat").visible and _game.get_node("EcranJeu").visible and _game.get_node("Panneau").visible)
	_check("%s : un « debut », pas d'« abandon »" % title, _journal.count("debut") == begun + 1 and _journal.count("abandon") == given_up)


func _fall_from(spot: Dictionary) -> void:
	_ball.go_to(spot.place + spot.way.cross(Vector3.UP) * 8.0)
	await _wait(1.6)


func _is_waiting_at(spot: Dictionary) -> bool:
	return _ball.global_position.distance_to(spot.place) < PLACE_M and _ball.linear_velocity.length() < STILL_MPS and absf(angle_difference(_camera.heading, spot.heading)) < 0.01


func _read_clock() -> String:
	return _game.get_node("EcranJeu/Temps")._written


func _read_seconds() -> float:
	var parts := _read_clock().replace(",", ".").split(":")
	return float(parts[0]) * 60.0 + float(parts[1])


func _wait(duration_s: float) -> void:
	for tick in roundi(duration_s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)
