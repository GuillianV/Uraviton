# The loading screen: there at the picture that follows « Jouer », deaf, gone as soon as the pictures are smooth, never stuck on a slow phone.
# A level with a problem never opens: the island is there again, and answers.
# The level is built once: the return to the island and « Jouer » again keep it, behind the same screen. Behind it too, every sheet has been drawn once and put away.
extends "res://tests/essai.gd"

const HOME := preload("res://accueil/accueil.tscn")
const SLOW_MS := 70  # a picture of a slow phone
const PREPARING := 8  # pictures that the sheet of the end takes
const LIMIT_MS := 20000  # a busy server takes up to 5 s

var _memory_path := "user://passage_%d.json" % OS.get_process_id()
var _is_slow := false


func _ready() -> void:
	for is_slow: bool in [false, true]:
		_is_slow = is_slow
		await _check_way("lent" if is_slow else "fluide")
	_is_slow = false
	await _check_broken_level()
	DirAccess.remove_absolute(_memory_path)
	_quit()


func _process(_delta: float) -> void:
	if _is_slow:
		OS.delay_msec(SLOW_MS)


func _wait(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _has_screen() -> bool:
	return get_tree().root.has_node(LoadingPassage.NAME)


## Until the fade, where the finger already plays.
func _is_deaf() -> bool:
	return _has_screen() and get_tree().root.get_node(LoadingPassage.NAME).get_child(0).is_processing_input()


func _touch(at: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = is_pressed
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))


func _drag(from: Vector2, slide: Vector2) -> void:
	for i in 2:  # the ball only knows a finger from its first place
		var event := InputEventScreenDrag.new()
		event.position = from + slide * i
		event.relative = slide * i
		Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))


func _find_scene() -> Node:
	return get_child(get_child_count() - 1)


## The whole loading screen, there at the picture that follows the tap.
func _pass(title: String) -> void:
	await _wait(2)
	_check("%s : l'écran est là" % title, _has_screen())
	var began_ms := Time.get_ticks_msec()
	while _has_screen() and Time.get_ticks_msec() - began_ms < LIMIT_MS:
		await _wait(1)
	_check("%s : l'écran s'en va" % title, not _has_screen())


func _check_way(title: String) -> void:
	var home: Home = HOME.instantiate()
	home.memory = GameMemory.new(_memory_path)
	add_child(home)
	await _wait(5)
	_check("%s : le niveau n'est pas encore prêt" % title, not home.loader.is_ready)
	home.get_node("FeuilleNiveau").play_pressed.emit()
	await _wait(1)
	_check("%s : l'écran est là à l'image suivante" % title, _has_screen())
	var began_ms := Time.get_ticks_msec()
	var drawn_ms := 0  # the level is there, behind the screen
	var hidden_ms := 0
	var hidden_count := 0
	while _has_screen() and Time.get_ticks_msec() - began_ms < LIMIT_MS:
		_touch(Vector2(200.0, 600.0), true)
		await _wait(1)
		if _is_deaf():
			_check("%s : le jeu n'entend rien" % title, _find_scene() is Home or _find_scene().get_node("Bille").since_finger_s == INF)
		if _find_scene() is Home or hidden_ms:
			continue
		if not drawn_ms:
			drawn_ms = Time.get_ticks_msec()
		if _is_deaf():
			hidden_count += 1
		else:
			hidden_ms = Time.get_ticks_msec() - drawn_ms
	if _is_slow:  # never a smooth picture: only the limit lets the level begin. Counted in pictures, a busy server changes nothing
		print("%s : niveau caché %d ms, %d images" % [title, hidden_ms, hidden_count])
		_check("%s : l'écran attend jusqu'à la limite" % title, hidden_ms >= LoadingPassage.LONGEST_MS - SLOW_MS)
		_check("%s : images toujours lentes, le niveau part quand même" % title, hidden_count <= LoadingPassage.LONGEST_MS / SLOW_MS + 3 + PREPARING)
	print("%s : écran parti après %d ms" % [title, Time.get_ticks_msec() - began_ms])
	_check("%s : l'écran s'en va" % title, not _has_screen())
	var game := _find_scene()
	_drag(Vector2(200.0, 600.0), Vector2(0.0, -20.0))
	await _wait(4)
	_check("%s : le jeu entend de nouveau" % title, game.get_node("Bille").since_finger_s < INF)
	_touch(Vector2(200.0, 600.0), false)
	_check("%s : la partie est là, l'accueil est parti" % title, game.has_node("Bille") and not is_instance_valid(home))
	var level: Level = game.level
	var start: Vector3 = level.start.place
	for i in 2:
		_check("%s : la feuille de fin est rangée %d" % [title, i], not game.get_node("Resultat").visible)
		game.get_node("Resultat").back_pressed.emit()
		await _pass("%s : retour %d" % [title, i])
		var island := _find_scene()
		_check("%s : retour %d, le niveau est gardé" % [title, i], island is Home and island.loader.is_ready and is_instance_valid(level) and not level.is_inside_tree())
		_check("%s : retour %d, l'île est nue" % [title, i], not island.place and island._sheets.values().all(func(sheet: Sheet) -> bool: return not sheet.visible))
		island.get_node("FeuilleNiveau").play_pressed.emit()
		await _pass("%s : jouer encore %d" % [title, i])
		game = _find_scene()
		_check("%s : jouer encore %d, le même niveau" % [title, i], game.level == level and level.is_inside_tree())
		await _wait(60)
		_check("%s : la bille tient sur le niveau gardé %d" % [title, i], game.get_node("Bille").global_position.distance_to(start) < 0.1)
	game.free()
	_check("%s : le niveau s'en va avec la partie" % title, not is_instance_valid(level))


func _check_broken_level() -> void:
	var path := "user://passage_faux_%d.json" % OS.get_process_id()
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var home: Home = HOME.instantiate()
	home.memory = GameMemory.new(_memory_path)
	add_child(home)
	home.loader = GameLoader.new(path)
	Engine.print_error_messages = false  # the problem of the level is wanted here
	home.get_node("FeuilleNiveau").play_pressed.emit()
	await _pass("niveau faux")
	Engine.print_error_messages = true
	DirAccess.remove_absolute(path)
	var island := _find_scene()
	_check("niveau faux : l'île est là, sans partie", island is Home)
	if island is Home:
		island.get_node("FeuilleNiveau").play_pressed.emit()  # its own level, a good one
		await _pass("après un niveau faux")
		_check("après un niveau faux : l'île répond encore", _find_scene().has_node("Bille"))
	_find_scene().free()
