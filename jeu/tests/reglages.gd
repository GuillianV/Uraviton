# The settings of the player: each one acts alone and at once, stays after a fall and a reload, and breaks nothing at both ends.
# godot --headless --path jeu --fixed-fps 60 res://tests/reglages.tscn
extends Node3D

const PATH := "user://test_reglages.cfg"
const RADIUS_M := 0.5
const JOINT_X_M := -11.0  # the joint between « Plaine » and « Virages »
const HIGHEST_JUMP_M := 0.005

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera
@onready var _start: Vector3 = _ball.global_position

var _player: PlayerSettings
var _failures := PackedStringArray()


func _ready() -> void:
	DirAccess.remove_absolute(PATH)
	_player = PlayerSettings.new(_ball.settings, PATH)
	_player.reset()
	var ours := _get_values()
	_check(PlayerSettings.ROWS.size() <= 6, "6 réglages au plus")
	for row in PlayerSettings.ROWS:
		_check(row.min <= ours[row.name] and ours[row.name] <= row.max, "%s : notre valeur est entre les deux bouts" % row.name)
		await _try_both_ends(row)
	await _try_all_together()
	await _check_kept(ours)
	DirAccess.remove_absolute(PATH)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## The same gestures at both ends: what each setting is for must clearly change.
func _try_both_ends(row: Dictionary) -> void:
	var results: Array[float] = []
	for value: float in [row.min, row.max]:
		_player.reset()
		_player.change(row.name, value)
		results.append(await _measure(row.name))
		await _check_unbroken("%s = %s" % [row.label, value])
	print("MESURE %s, de %s à %s : %.2f puis %.2f" % [row.label, row.min, row.max, results[0], results[1]])
	_check(absf(results[1] - results[0]) > 0.3 * maxf(absf(results[0]), absf(results[1])), "%s : l'écart se sent" % row.label)
	_player.reset()


func _measure(name: String) -> float:
	match name:
		"max_speed_mps":  # speed after many gestures
			await _put(Vector3(-11, RADIUS_M, 18), Vector3.ZERO)
			for gesture in 4:
				await _swipe(Vector2(0, -400))
			return _get_speed()
		"push_spread_s":  # speed at the end of one gesture
			await _put(Vector3(0, RADIUS_M, 18), Vector3.ZERO)
			await _swipe(Vector2(0, -161))
			return _get_speed()
		"turn_strength":  # degrees turned at 8 m/s
			await _put(Vector3(0, RADIUS_M, 18), Vector3(0, 0, -8))
			await _swipe(Vector2(161, 0))
			await _wait(36)
			return rad_to_deg(Vector3.FORWARD.angle_to(_ball.linear_velocity))
		"drag_per_s":  # speed left after one second
			await _put(Vector3(0, RADIUS_M, 18), Vector3(0, 0, -8))
			await _wait(120)
			return _get_speed()
		"wall_bounce":  # speed given back by a wall
			await _put(Vector3(-18, RADIUS_M, 10), Vector3(-10, 0, 0))
			await _wait(30)
			return _ball.linear_velocity.x
	await _put(Vector3(0, RADIUS_M, 18), Vector3.ZERO)  # push_mps_per_pixel: speed after one gesture
	await _swipe(Vector2(0, -161))
	await _wait(36)
	return _get_speed()


func _try_all_together() -> void:
	for end: String in ["min", "max"]:
		for row in PlayerSettings.ROWS:
			_player.change(row.name, row[end])
		await _check_unbroken("tout au bout « %s »" % end)
	# The fastest ball there can be.
	_player.change("drag_per_s", 0.2)
	await _check_unbroken("la plus rapide")


## At the greatest speed: no jump over a joint, no wall passed through, never faster than the limit.
func _check_unbroken(title: String) -> void:
	var limit: float = _ball.settings.max_speed_mps
	for shift in 3:
		await _put(Vector3(JOINT_X_M, RADIUS_M, 1.0 + shift * 0.035), Vector3(0, 0, -limit))
		var highest := 0.0
		for tick in int(120 * 2.5 / limit):
			await get_tree().physics_frame
			highest = maxf(highest, _ball.global_position.y - RADIUS_M)
		_check(highest < HIGHEST_JUMP_M, "%s : la bille saute de %.0f mm à la jointure" % [title, highest * 1000.0])
	for way: Vector3 in [Vector3.LEFT, Vector3.BACK, Vector3(-1, 0, 1).normalized()]:
		await _put(Vector3(-17, RADIUS_M, 17), way * limit)
		var fastest := 0.0
		for tick in 240:
			if tick % 60 < 24:
				_ball.push(Vector2(way.x, way.z).rotated(_camera.get_push_heading()) * 15.0)
			await get_tree().physics_frame
			fastest = maxf(fastest, _get_speed())
			var place := _ball.global_position
			if place.x < -20.0 or place.z > 20.0 or place.y < 0.4:
				_check(false, "%s : la bille passe un mur en %s" % [title, place])
				break
		_check(fastest < limit + 0.05, "%s : %.1f m/s au lieu de %.1f au plus" % [title, fastest, limit])


func _check_kept(ours: Dictionary) -> void:
	_player.reset()
	_player.change("wall_bounce", 0.9)
	_player.change("push_mps_per_pixel", 99.0)
	var chosen := _get_values()
	_check(is_equal_approx(chosen.push_mps_per_pixel, 0.07), "une valeur trop grande est ramenée au bout")
	await _put(Vector3(25, RADIUS_M, 10), Vector3.ZERO)
	for tick in 240:
		await get_tree().physics_frame
	_check(_ball.global_position.distance_to(_start) < 0.1, "la bille est tombée et revenue")
	_check(_get_values() == chosen, "les valeurs restent après une chute")

	var fresh: DrivingSettings = ResourceLoader.load(_ball.settings.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	var reloaded := PlayerSettings.new(_with_path(fresh), PATH)
	for row in PlayerSettings.ROWS:
		_check(is_equal_approx(fresh.get(row.name), chosen[row.name]), "%s reste après un rechargement" % row.label)
	reloaded.reset()
	for row in PlayerSettings.ROWS:
		_check(is_equal_approx(fresh.get(row.name), ours[row.name]), "« Remettre » rend notre %s" % row.label)
	_player.reset()
	_check(_get_values() == ours, "« Remettre » rend nos valeurs à la bille")
	_player.send()

	# A new version with another value of ours: the kept one is forgotten.
	_player.change("wall_bounce", 0.9)
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("ours", "wall_bounce", 0.3)
	file.save(PATH)
	PlayerSettings.new(_ball.settings, PATH)
	_check(is_equal_approx(_ball.settings.wall_bounce, ours.wall_bounce), "une nouvelle version remplace une valeur gardée")


## A copy read apart from the cache has no path, and PlayerSettings needs it to find our values.
func _with_path(settings: DrivingSettings) -> DrivingSettings:
	if settings.resource_path.is_empty():
		settings.set_path_cache(_ball.settings.resource_path)
	return settings


func _get_values() -> Dictionary:
	var values := {}
	for row in PlayerSettings.ROWS:
		values[row.name] = _ball.settings.get(row.name)
	return values


func _put(place: Vector3, speed: Vector3) -> void:
	_ball.go_to(place)
	_camera.place_behind(0.0)
	await _wait(30)
	_ball.linear_velocity = speed


## 0.2 s, by the door of the finger.
func _swipe(travel: Vector2) -> void:
	for tick in 24:
		_ball.push(travel / 24.0)
		await get_tree().physics_frame


func _wait(ticks: int) -> void:
	for tick in ticks:
		await get_tree().physics_frame


func _get_speed() -> float:
	return Vector2(_ball.linear_velocity.x, _ball.linear_velocity.z).length()


func _check(is_true: bool, rule: String) -> void:
	if not is_true:
		_failures.append(rule)
