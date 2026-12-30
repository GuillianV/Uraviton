# The cards at the end of a game, one for each new feat, with a real finger: they come after the feast, « Recommencer » answers before them and through them, and they leave with it. From one to six, all fit.
# godot --headless --path jeu --fixed-fps 60 res://tests/carte_haut_fait.tscn
extends Node3D

const SCREENS: Array[Vector2i] = [Vector2i(360, 614), Vector2i(932, 476)]

var _path := "user://test_carte_%d.json" % OS.get_process_id()
var _game: Node3D
var _cards: Control
var _button: Control
var _failures := PackedStringArray()


func _ready() -> void:
	for screen in SCREENS:
		get_window().size = screen
		var title := "%d x %d" % [screen.x, screen.y]
		await _check_cards(title)
		await _check_places(title)
	DirAccess.remove_absolute(_path)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check_cards(title: String) -> void:
	_open()
	await _wait(0.1)
	_end()
	_check("%s : la première arrivée garde les trois" % title, _game.memory.feats == ["arrivee", "minute", "sans_chute"])
	await _wait(0.65)
	_check("%s : pendant la fête, les trois cartes sont encore hors de l'écran" % title, _cards.get_child_count() == 3 and _find_places().all(func(place: Rect2) -> bool: return place.end.y <= 0.0))
	await _tap()
	_check("%s : « Recommencer » a déjà répondu" % title, _is_playing())
	await _wait(2.0)
	_check("%s : aucune carte ne vient sur la partie suivante" % title, _cards.get_child_count() == 0)
	_end()
	await _wait(2.2)
	_check("%s : rien de nouveau, pas de carte" % title, _game.get_node("Resultat").visible and _cards.get_child_count() == 0)
	_game.free()

	_open()
	await _wait(0.1)
	_end()
	await _wait(2.2)
	_check("%s : après la fête, les trois, la plus rare en haut" % title, _cards.get_children().map(func(card: FeatCard) -> String: return card.feat) == ["sans_chute", "minute", "arrivee"])
	_check_fit(title)
	var card: FeatCard = _cards.get_child(0)
	card.global_position = _button.get_global_rect().get_center() - card.size / 2.0
	_check("%s : posée exprès sur « Recommencer »" % title, card.get_global_rect().has_point(_button.get_global_rect().get_center()))
	await _tap()
	_check("%s : un appui à travers elle recommence, et toutes partent" % title, _is_playing() and _cards.get_child_count() == 0)
	_game.free()


## Each number of cards, from the first one to all.
func _check_places(title: String) -> void:
	_open()
	await _wait(0.1)
	var feats: Array[String] = []
	feats.assign(Feats.ALL.keys())
	for count in range(1, feats.size() + 1):
		_game.get_node("Resultat").show_result(30.0, 0.0, Feats.sort_by_rarity(feats.slice(0, count)))
		await _wait(2.2)
		_check("%s : %d cartes" % [title, count], _cards.get_child_count() == count)
		_check_fit("%s, %d" % [title, count])
	_game.free()


## They are down, whole, apart from each other and from the sheet, and their titles have room.
func _check_fit(title: String) -> void:
	var paper: Rect2 = _game.get_node("Resultat/Papier").get_global_rect()
	var places := _find_places()
	_check("%s : la première est en haut" % title, is_equal_approx(places[0].position.y, Style.CARD_TOP))
	for i in places.size():
		var card: FeatCard = _cards.get_child(i)
		_check("%s : carte %d entière, loin de la feuille" % [title, i + 1], get_viewport().get_visible_rect().encloses(places[i]) and not places[i].intersects(paper))
		_check("%s : carte %d sur aucune autre" % [title, i + 1], not places.slice(i + 1).any(func(other: Rect2) -> bool: return other.intersects(places[i])))
		var widest := 0.0
		for line in card._lines:
			widest = maxf(widest, FeatCard._measure(line, card._look.title_size))
		_check("%s : titre %d, %.0f pour %.0f de place" % [title, i + 1, widest, card.get_title_width()], widest <= card.get_title_width() and card._lines.size() <= 2)


func _find_places() -> Array:
	return _cards.get_children().map(func(card: FeatCard) -> Rect2: return card.get_global_rect())


## A new player.
func _open() -> void:
	DirAccess.remove_absolute(_path)
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = "res://niveaux/tutoriel.json"
	_game.memory = GameMemory.new(_path)
	add_child(_game)
	_cards = _game.get_node("Resultat/HautsFaits")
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
