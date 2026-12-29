# The whole main scene: one hit makes one sound and one picture, « Recommencer » puts all back, the panel changes the ball and sends our units.
# godot --headless --path jeu --fixed-fps 60 res://tests/branchement.tscn
extends Node3D

const PATH := "user://reglages.cfg"
const RADIUS_M := 0.5
const LEFT_WALL := Vector3(-18, RADIUS_M, 10)  # 1.2 m from the face of « Ouest »
const MATTERS := {
	"herbe": Vector3(0, RADIUS_M, 10), "bois": Vector3(0, 1.7, -5), "granit": Vector3(-14, RADIUS_M, -16),
	"quartz": Vector3(-20, 0.8 + RADIUS_M, 5), "plastique": Vector3(9, 1.2 + RADIUS_M, 12),
}

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera
@onready var _start: Vector3 = _ball.global_position

var _hits: Array[Dictionary] = []
var _sounds := 0
var _pictures := 0
var _next_player: AudioStreamPlayer
var _old_progress := 1.0
var _last_x := 0.0  # speed before the hit
var _fastest_back := 0.0
var _journal := JournalReader.new()
var _failures := PackedStringArray()


## Reads what the game says to the page: off the browser, the journal prints it.
class JournalReader extends Logger:
	var lines: Array[Dictionary] = []

	func _log_message(message: String, _is_error: bool) -> void:
		if message.begins_with("JOURNAL "):
			lines.append(JSON.parse_string(message.trim_prefix("JOURNAL ")))

	func find(kind: String) -> Array[Dictionary]:
		return lines.filter(func(line: Dictionary) -> bool: return line.kind == kind)


func _ready() -> void:
	process_physics_priority = 1  # after the ball
	OS.add_logger(_journal)
	_ball.wall_hit.connect(func(place: Vector3, normal: Vector3, lost_mps: float) -> void: _hits.append({"place": place, "normal": normal, "lost": lost_mps}))
	$Principal/Panneau.reset_pressed.emit()  # whatever an older run kept
	await _check_hits()
	await _check_rolls()
	await _check_restart()
	await _check_panel()
	OS.remove_logger(_journal)
	DirAccess.remove_absolute(PATH)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## Counts the sounds and the pictures that start, not the calls. A sound takes the first player of the list and puts it last.
func _physics_process(_delta: float) -> void:
	var player: AudioStreamPlayer = $Principal/Sons._hit_players[0]
	_sounds += int(player != _next_player)
	_next_player = player
	var progress: float = $Principal/Choc._progress
	_pictures += int(progress < _old_progress)
	_old_progress = progress
	_fastest_back = maxf(_fastest_back, _ball.linear_velocity.x)
	_last_x = _ball.linear_velocity.x if _hits.is_empty() else _last_x


func _check_hits() -> void:
	for speed: float in [3.0, 6.0, 12.0]:
		await _put(LEFT_WALL, Vector3(-speed, 0, 0))
		await _wait(90)
		_say_hits("mur de face à %.0f m/s" % speed)
		_check(_hits.size() == 1 and _sounds == 1 and _pictures == 1, "un choc à %.0f m/s = un son et un éclat" % speed)
		if _hits:
			var lost := _fastest_back - _last_x
			_check(absf(_hits[0].lost - lost) < 0.03 * lost, "la vitesse perdue est juste : %.1f au lieu de %.1f" % [_hits[0].lost, lost])
			_check(_hits[0].normal.is_equal_approx(Vector3.RIGHT), "la normale va du mur vers la bille")
			_check(absf(_hits[0].place.x + 19.7) < 0.1 and absf(_hits[0].place.z - 10.0) < 0.1, "le choc est au point touché, pas en %s" % _hits[0].place)
	await _put(Vector3(9, RADIUS_M, 15), Vector3(0, 0, -8))
	await _wait(60)
	_say_hits("bloc à 8 m/s")
	_check(_hits.size() == 1 and _sounds == 1 and _pictures == 1, "un choc contre un bloc = un son et un éclat")

	# Along the wall, the finger always pushing against it.
	await _put(Vector3(-19.2, RADIUS_M, 18), Vector3(0, 0, -8))
	for tick in 240:
		_ball.push(Vector2(-3, -1).rotated(_camera.heading))
		await get_tree().physics_frame
	_say_hits("le long du mur, doigt appuyé contre lui 2 s")
	_check(_sounds == 0 and _pictures == 0, "rouler le long d'un mur ne déclenche rien")

	# The same with the strongest push and strong gestures, one after the other.
	$Principal/Panneau.setting_changed.emit("push_mps_per_pixel", 100.0)
	$Principal/Panneau.setting_changed.emit("wall_bounce", 100.0)
	await _put(Vector3(-19.2, RADIUS_M, 18), Vector3(0, 0, -4))
	for tick in 240:
		if tick % 60 < 24:
			_ball.push(Vector2(-161, -30).rotated(_camera.heading) / 24.0)
		await get_tree().physics_frame
	_say_hits("le même, accélération et rebond au plus fort")
	_check(_sounds <= 4, "pas plus d'un choc par geste contre le mur")
	$Principal/Panneau.reset_pressed.emit()

	await _put(Vector3(-17, RADIUS_M, 18), Vector3(-8, 0, -8))
	for tick in 240:
		_ball.push(Vector2(-3, -1).rotated(_camera.heading))
		await get_tree().physics_frame
	_say_hits("arrivée de biais, puis doigt appuyé contre le mur 2 s")
	_check(_sounds >= 1 and _sounds == _pictures, "chaque son a son éclat")

	# In the corner of two walls, touching both.
	await _put(Vector3(-17, RADIUS_M, 17), Vector3(-6, 0, 6))
	for tick in 600:  # the bounces die out in 3 s
		_ball.push(Vector2(-3, 3).rotated(_camera.heading))
		await get_tree().physics_frame
		if tick == 359:
			_say_hits("arrivée dans un coin, 3 s")
			_sounds = 0
			_hits.clear()
			_pictures = 0
	print("MESURE la bille est dans le coin, en ", _ball.global_position)
	_say_hits("doigt appuyé vers le coin, 2 s de plus")
	_check(_hits.is_empty() and _sounds == 0 and _pictures == 0, "une bille tenue dans un coin ne déclenche rien")

	await _put(Vector3(0, RADIUS_M, 10), Vector3.ZERO)
	_ball.go_to(Vector3(0, 3, 10))
	await _wait(120)
	_say_hits("tombée de 2,5 m sur le sol")
	_check(_sounds == 0, "retomber sur le sol n'est pas un choc de mur")


func _check_rolls() -> void:
	for matter: String in MATTERS:
		await _put(MATTERS[matter], Vector3.ZERO)
		_check(_ball.get_floor_material() == matter, "%s reconnu, pas « %s »" % [matter, _ball.get_floor_material()])
	await _put(Vector3(0, RADIUS_M, 18), Vector3(0, 0, -6))
	var silent := 0
	for tick in 120:
		await get_tree().physics_frame
		silent += int($Principal/Sons._roll_share == 0.0)
	print("MESURE pas sans contact en roulant 1 s sur l'herbe : %d sur 120" % silent)
	_check(silent <= 2, "le roulement ne se coupe pas au sol")
	_ball.go_to(Vector3(0, 6, 10))
	await _wait(30)
	_check(_ball.linear_velocity.y < -1.0 and $Principal/Sons._roll_share == 0.0, "pas de roulement en l'air")


func _check_restart() -> void:
	$Principal/Panneau.setting_changed.emit("wall_bounce", 100.0)
	await _put(Vector3(-11, RADIUS_M, 5), Vector3(-8, 0, 0))
	_camera.place_behind(PI / 2.0)
	for tick in 20:
		_ball.push(Vector2(5, -5))
		await get_tree().physics_frame
	$Principal/EcranJeu.restart_pressed.emit()
	await _wait(60)
	_check(_ball.global_position.distance_to(_start) < 0.01 and _ball.linear_velocity.length() < 0.05, "recommencer : la bille est arrêtée au départ")
	_check(absf(_camera.heading) < 0.001 and absf(_camera.global_position.z - _start.z - _ball.settings.camera_distance_m) < 0.01, "recommencer : la caméra est derrière la bille")
	_check(is_equal_approx(_ball.settings.wall_bounce, 0.95), "recommencer garde les réglages")
	var notes := _journal.find("abandon")
	_check(notes.size() == 1 and notes[0].get("niveau") == 0.0, "recommencer écrit un seul « abandon », avec le niveau")


func _check_panel() -> void:
	var panel := $Principal/Panneau
	var fresh: DrivingSettings = ResourceLoader.load(_ball.settings.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	panel.reset_pressed.emit()
	for row in PlayerSettings.ROWS:
		_check(is_equal_approx(_ball.settings.get(row.name), fresh.get(row.name)), "« Remettre » rend notre %s" % row.label)
	for row: Dictionary in $Principal.player_settings.get_rows():
		_check(row.min == 0.0 and row.max == 100.0 and row.value == roundf(row.value), "%s se montre de 0 à 100" % row.label)
	for place: float in [0.0, 37.0, 100.0]:
		for row in PlayerSettings.ROWS:
			panel.setting_changed.emit(row.name, place)
		for row: Dictionary in $Principal.player_settings.get_rows():
			_check(row.value == place, "%s mis à %.0f se montre à %.0f" % [row.label, place, row.value])

	panel.reset_pressed.emit()
	panel.setting_changed.emit("push_mps_per_pixel", 50.0)
	panel.send_pressed.emit()
	await _wait(2)
	var sent: Array[Dictionary] = _journal.find("reglages")
	_check(sent.size() == 1, "« Envoyer » envoie une fois")
	if sent:
		print("MESURE envoyé : ", sent[0].valeurs)
		_check(sent[0].valeurs.size() == PlayerSettings.ROWS.size(), "tous les réglages sont envoyés")
		for row in PlayerSettings.ROWS:
			var wanted: float = 0.038 if row.name == "push_mps_per_pixel" else fresh.get(row.name)
			_check(is_equal_approx(sent[0].valeurs.get(row.name, INF), wanted), "%s est envoyé dans l'unité de conduite.tres" % row.name)
	panel.reset_pressed.emit()


## The counts start again after the ball settled.
func _put(place: Vector3, speed: Vector3) -> void:
	_ball.go_to(place)
	_camera.place_behind(0.0)
	await _wait(60)
	_ball.linear_velocity = speed
	_hits.clear()
	_sounds = 0
	_pictures = 0
	_fastest_back = 0.0


func _say_hits(title: String) -> void:
	print("MESURE %s : %d chocs %s, %d sons, %d éclats" % [title, _hits.size(), _hits.map(func(one: Dictionary) -> float: return snappedf(one.lost, 0.01)), _sounds, _pictures])


func _wait(ticks: int) -> void:
	for tick in ticks:
		await get_tree().physics_frame


func _check(is_true: bool, rule: String) -> void:
	if not is_true:
		_failures.append(rule)
