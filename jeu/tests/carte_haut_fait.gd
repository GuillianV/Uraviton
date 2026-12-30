# The card of a feat at the end of a game, with a real finger: it comes after the feast, « Recommencer » answers before it and through it, and it leaves with it.
# godot --headless --path jeu --fixed-fps 60 res://tests/carte_haut_fait.tscn
extends Node3D

const SCREENS: Array[Vector2i] = [Vector2i(360, 614), Vector2i(932, 516)]

var _path := "user://test_carte_%d.json" % OS.get_process_id()
var _game: Node3D
var _card: FeatCard
var _button: Control
var _failures := PackedStringArray()


func _ready() -> void:
	for screen in SCREENS:
		get_window().size = screen
		await _check_card("%d x %d" % [screen.x, screen.y])
	DirAccess.remove_absolute(_path)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check_card(title: String) -> void:
	_open()
	await _wait(0.1)
	_end()
	_check("%s : la première arrivée garde les trois" % title, _game.memory.feats == ["arrivee", "minute", "sans_chute"])
	await _wait(0.65)
	_check("%s : pendant la fête, la carte est encore hors de l'écran" % title, _card.get_global_rect().end.y <= 0.0)
	await _tap()
	_check("%s : « Recommencer » a déjà répondu" % title, _is_playing())
	await _wait(2.0)
	_check("%s : la carte ne vient pas sur la partie suivante" % title, not _card.is_visible_in_tree())
	_end()
	await _wait(2.2)
	_check("%s : rien de nouveau, pas de carte" % title, _game.get_node("Resultat").visible and not _card.visible)
	_game.free()

	_open()
	await _wait(0.1)
	_end()
	await _wait(2.2)
	var place := _card.get_global_rect()
	var paper: Rect2 = _game.get_node("Resultat/Papier").get_global_rect()
	_check("%s : après la fête, elle est en haut, entière, loin de la feuille" % title, _card.is_visible_in_tree() and is_equal_approx(place.position.y, Style.CARD_TOP) and get_viewport().get_visible_rect().encloses(place) and not place.intersects(paper))
	_card.global_position = _button.get_global_rect().get_center() - _card.size / 2.0
	_check("%s : posée exprès sur « Recommencer »" % title, _card.get_global_rect().has_point(_button.get_global_rect().get_center()))
	await _tap()
	_check("%s : un appui à travers elle recommence, et elle part" % title, _is_playing() and not _card.is_visible_in_tree())
	_game.free()


## A new player.
func _open() -> void:
	DirAccess.remove_absolute(_path)
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = "res://niveaux/tutoriel.json"
	_game.memory = GameMemory.new(_path)
	add_child(_game)
	_card = _game.get_node("Resultat/HautFait")
	_button = _game.get_node("Resultat/Papier/Principal")


func _end() -> void:
	_game._time_s = 30.0
	_game._end()


func _is_playing() -> bool:
	return not _game._is_finished and not _game.get_node("Resultat").visible and _game.get_node("EcranJeu").visible


## In the middle of « Recommencer ».
func _tap() -> void:
	for is_pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = _button.get_global_rect().get_center()
		event.pressed = is_pressed
		Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
		await _wait(0.05)


func _wait(duration_s: float) -> void:
	for tick in roundi(duration_s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)
