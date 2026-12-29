# A whole game on the example: the clock, a fall, a relay, the mast touched at any speed and from any side, missed then touched, and starting again.
# godot --headless --path jeu --fixed-fps 60 res://tests/partie.tscn
extends Node3D

const EXAMPLE := "res://parcours/exemple.json"
const PLACE_M := 0.05
const STILL_MPS := 0.05
const BEFORE_MAST_M := 3.0
const NEAR_M := 3.0  # where the ball must stop
## Speed, way (degrees to the right of the road), side of the mast (metres to the right), height above the floor at the beginning.
const ARRIVALS := [
	[2.0, 0.0, 0.0, 0.0], [8.0, 0.0, 0.0, 0.0], [16.0, 0.0, 0.0, 0.0], [16.0, 0.0, 1.0, 0.0], [16.0, 30.0, 0.3, 0.0], [16.0, -80.0, -1.0, 0.0], [16.0, 180.0, 0.5, 0.0],
	[16.0, 0.0, 0.0, 3.0], [8.0, 20.0, 0.9, 6.0], [16.0, 0.0, 1.2, 7.0],
]
## Speed, side of the mast in metres.
const MISSES := [[6.0, 1.4], [8.0, -2.0], [12.0, 2.0], [16.0, 2.0]]
const THUMB_PX := 7.5  # each step: the slides of the user, 290 pixels every 0.32 s
const RETURN_MPS := 5.0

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
	for miss: Array in MISSES:
		await _check_miss(miss)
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


## The finger goes on pushing after the mast, and the ball stays on the floor all the same.
func _check_arrival(arrival: Array) -> void:
	var title := "%.0f m/s, %.0f°, à %.1f m du milieu, à %.0f m de haut" % arrival
	var done := _journal.count("reussite")
	var falls := _journal.count("chute")
	var begun := _journal.count("debut")
	var given_up := _journal.count("abandon")
	var finish := _level.finish
	var right: Vector3 = finish.way.cross(Vector3.UP)
	var way: Vector3 = finish.way.rotated(Vector3.UP, -deg_to_rad(arrival[1]))
	_ball.push(Vector2(0, -10))
	await _wait(0.5)
	_ball.go_to(finish.place + way.cross(Vector3.UP) * arrival[2] + Vector3.UP * arrival[3] - way * BEFORE_MAST_M)
	_camera.place_behind(finish.heading)
	_ball.linear_velocity = way * arrival[0]
	var farthest := 0.0
	var touched_at := Vector3.INF
	var clock := ""
	for tick in 4 * Engine.physics_ticks_per_second:
		_ball.push(Vector2(2, -8))
		await get_tree().physics_frame
		var gap: Vector3 = _ball.global_position - finish.place
		if not clock and _journal.count("reussite") > done:
			clock = _read_clock()
			touched_at = gap
		if clock:
			farthest = maxf(farthest, Vector2(gap.x, gap.z).length())
	var gap: Vector3 = _ball.global_position - finish.place
	print("MESURE %s : touché à %.2f m du milieu du mât et %.1f m de haut, au plus loin %.2f m, arrêt à %.2f m" % [title, Vector2(touched_at.x, touched_at.z).length(), touched_at.y, farthest, Vector2(gap.x, gap.z).length()])
	_check("%s : la bille reste sur le sol, arrêtée près du mât" % title, absf(gap.y) < PLACE_M and _ball.linear_velocity.length() < STILL_MPS and maxf(absf(gap.dot(finish.way)), absf(gap.dot(right))) < NEAR_M + PLACE_M)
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


## Beside the mast nothing happens, then the finger brings the ball back to it.
func _check_miss(miss: Array) -> void:
	var title := "à côté, %.0f m/s, à %.1f m du milieu" % miss
	var done := _journal.count("reussite")
	var falls := _journal.count("chute")
	var finish := _level.finish
	_ball.push(Vector2(0, -10))
	await _wait(0.5)
	_ball.go_to(finish.place + finish.way.cross(Vector3.UP) * miss[1] - finish.way * BEFORE_MAST_M)
	_camera.place_behind(finish.heading)
	_ball.linear_velocity = finish.way * miss[0]
	var free_mps: float = miss[0]
	for tick in 2 * Engine.physics_ticks_per_second:
		if (_ball.global_position - finish.place).dot(finish.way) >= Level.TOUCH_M:
			break
		await get_tree().physics_frame
		free_mps = free_mps * exp(-_ball.settings.drag_per_s / Engine.physics_ticks_per_second) - _ball.settings.rolling_brake_mps2 / Engine.physics_ticks_per_second
	_check("%s : rien ne finit, rien ne freine (%.2f m/s, seule %.2f)" % [title, _ball.linear_velocity.length(), free_mps], _journal.count("reussite") == done and absf(_ball.linear_velocity.length() - free_mps) < 0.2)
	var farthest := 0.0
	var ticks := 0
	while _journal.count("reussite") == done and _journal.count("chute") == falls and ticks < 10 * Engine.physics_ticks_per_second:
		var gap: Vector3 = _ball.global_position - finish.place
		farthest = maxf(farthest, gap.dot(finish.way))
		var wanted := (-gap * Vector3(1, 0, 1)).normalized() * RETURN_MPS - _ball.linear_velocity * Vector3(1, 0, 1)
		var travel := wanted.normalized().rotated(Vector3.UP, -_camera.get_push_heading()) * minf(THUMB_PX, wanted.length() * THUMB_PX)
		_ball.push(Vector2(travel.x, travel.z))
		await get_tree().physics_frame
		ticks += 1
	print("MESURE %s : le doigt la retient, %.1f m après le mât au plus loin ; touché %.1f s après être passée" % [title, farthest, float(ticks) / Engine.physics_ticks_per_second])
	_check("%s : elle revient toucher le mât, sans chute" % title, _journal.count("reussite") == done + 1 and _journal.count("chute") == falls)
	_game.get_node("Resultat").restart_pressed.emit()
	await _wait(0.5)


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
