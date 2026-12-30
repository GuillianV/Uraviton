# Players who do not know the home island, with real touches, many of them: how many gestures and seconds before the card of the islet, and does the card ever come or go when it should not.
# From the root: XDG_DATA_HOME=/tmp/h godot --headless --path jeu --fixed-fps 60 res://essais/hasard.tscn -- taille=360x614 etape=0 joueur=hasard parties=96 graine=1 [suivi=1]
# joueur: « hasard » pushes any way ; « haut » upwards within 60° ; « vise » towards the islet within 25° ; « touche » taps the islet at once ; « appuis » taps anywhere ;
#   « bas » and « milieu » start on the islet and want to go home, straight down or towards the middle of the island, within 20° ; « tremble » stays on the islet with very small gestures, 40 of them.
# suivi=1: tells each gesture. panne=1: opens the card under the finger, then closes it, to hear the alerts. The last line is JSON, for hasard.py, which runs them all. A player is the same again with the same seed. Side effects: a file in user://, removed.
extends Node

const HOME := preload("res://accueil/accueil.tscn")
const MOST_GESTURES := 60
const FRAMES_PER_S := 60.0
const SHORT_CARD_S := 0.3  # a card that goes sooner was not seen: it blinked
const LENGTHS_PX := Vector2(60.0, 300.0)  # his own gestures on the island are 147 to 356 px long: a new player also makes shorter ones
const TREMBLE_PX := Vector2(3.0, 45.0)  # around the 24 px that make a slide
const GESTURE_S := Vector2(0.12, 0.35)
const PAUSE_S := Vector2(0.4, 1.6)
const LOOK_S := Vector2(0.8, 2.5)  # before the first one

var _options := {"taille": "390x844", "etape": "0", "joueur": "hasard", "parties": "96", "graine": "1", "suivi": "0", "panne": "0"}
var _dice := RandomNumberGenerator.new()
var _home: Home
var _loader: GameLoader
var _frame := 0  # of this player
var _slid_at := -999  # the last time the finger pushed the ball
var _has_card := false
var _was_down := false
var _card_at := 0
var _first_card := -1  # frame
var _openings := 0
var _alerts: Array[String] = []
var _no_play := 0  # frames without any « Jouer » on the island, the ball not rolling by itself
var _seed := 0


func _ready() -> void:
	OS.low_processor_usage_mode = false
	Engine.max_fps = 0
	for option in OS.get_cmdline_user_args():
		_options[option.get_slice("=", 0)] = option.get_slice("=", 1)
	var sides: PackedStringArray = _options.taille.split("x")
	get_window().size = Vector2i(int(sides[0]), int(sides[1]))
	var gestures: Array[int] = []
	var times: Array[float] = []
	var lost: Array[int] = []
	var openings := 0
	for i in int(_options.parties):
		_seed = int(_options.graine) + i
		_dice.seed = _seed
		await _open()
		var count: int = await _play(_options.joueur)
		openings += _openings
		if count > 0:
			gestures.append(count)
			times.append(_get_end_frame() / FRAMES_PER_S)
		else:
			lost.append(_seed)
		_loader = _home.loader
		_home.free()
	gestures.sort()
	times.sort()
	for alert in _alerts:
		print(alert)
	print(JSON.stringify({"taille": _options.taille, "etape": int(_options.etape), "joueur": _options.joueur, "parties": int(_options.parties), "arrives": gestures.size(), "gestes": _sum_up(gestures), "secondes": _sum_up(times), "un_geste": gestures.count(1),
		"jamais": lost, "ouvertures": openings, "tous_gestes": gestures, "tous_s": times, "alertes": _alerts.size(), "sans_jouer_s": _no_play / FRAMES_PER_S}))
	get_tree().quit()


## Middle, the one that 9 out of 10 do not pass, worst.
func _sum_up(sorted: Array) -> Array:
	if not sorted:
		return []
	return [snappedf(sorted[sorted.size() / 2], 0.1), snappedf(sorted[mini(ceili(sorted.size() * 0.9) - 1, sorted.size() - 1)], 0.1), snappedf(sorted[-1], 0.1)]


func _open() -> void:
	var path := "user://hasard_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	if int(_options.etape):
		memory.add_feat(GameMemory.FIRST_FINISH)
	_home = HOME.instantiate()
	_home.memory = memory
	_home.loader = _loader
	add_child(_home)
	DirAccess.remove_absolute(path)
	_frame = 0
	_slid_at = -999
	_has_card = false
	_was_down = false
	_first_card = -1
	_openings = 0
	while not _home.loader.is_ready:
		await _wait(1.0 / FRAMES_PER_S)
	_frame = 0


## How many gestures it took, 0 if never.
func _play(kind: String) -> int:
	var wants_home := kind in ["bas", "milieu"]
	if wants_home or kind == "tremble":
		var at: Vector2 = HomePlaces.STAGES[_home.memory.stage].ilot
		_home._ball._place = _home._places._keep_on_islet(at + Vector2(_dice.randf_range(-1.5, 1.5), _dice.randf_range(-1.1, 1.1)), "ilot")
		_home._ball._put()
	await _wait(_dice.randf_range(LOOK_S.x, LOOK_S.y))
	for i in MOST_GESTURES if kind != "tremble" else 40:
		match kind:
			"touche":
				var zone := _home.get_zone("ilot")
				await _tap(zone.get_center() + Vector2(_dice.randfn(0.0, 12.0), _dice.randfn(0.0, 12.0)))
				await _wait(2.5)
			"appuis":
				await _tap(_find_start())
				await _wait(_dice.randf_range(PAUSE_S.x, PAUSE_S.y))
			_:
				await _slide(_find_travel(kind))
				await _wait(_dice.randf_range(PAUSE_S.x, PAUSE_S.y))
		if int(_options.suivi):
			print("graine %d, geste %d, %.1f s : boule (%.2f ; %.2f), %.2f m/s, carte %s" % [_seed, i + 1, _frame / FRAMES_PER_S, _home._ball._place.x, _home._ball._place.y, _home._ball.speed.length(), _has_card])
		if wants_home and _home._places.is_on_land(_home._ball._place) or _first_card >= 0 and not wants_home and kind != "tremble":
			return i + 1
	return 1 if kind == "tremble" else 0


func _get_end_frame() -> int:
	return _first_card if _first_card >= 0 and _options.joueur not in ["bas", "milieu", "tremble"] else _frame


func _find_travel(kind: String) -> Vector2:
	var away := Vector2.UP
	var error_deg := 180.0
	match kind:
		"haut":
			error_deg = 60.0
		"vise":
			away = _home.get_zone("ilot").get_center() - _get_ball_px()
			error_deg = 25.0
		"bas":
			away = Vector2.DOWN
			error_deg = 20.0
		"milieu":
			away = _home._camera.unproject_position(_home._places.get_ring()) - _get_ball_px()
			error_deg = 20.0
	var lengths := TREMBLE_PX if kind == "tremble" else LENGTHS_PX
	return away.normalized().rotated(deg_to_rad(_dice.randf_range(-error_deg, error_deg))) * _dice.randf_range(lengths.x, lengths.y)


func _is_on_button(at: Vector2) -> bool:
	if _home.find_place(at) in ["atelier", "arbre"]:
		return true
	for path in ["AccueilBoutons/Jouer", "FeuilleNiveau/Papier/Principal"]:
		var button := _home.get_node_or_null(path) as Control
		if button and button.is_visible_in_tree() and button.get_global_rect().grow(4.0).has_point(at):
			return true
	return false


func _get_ball_px() -> Vector2:
	return _home._camera.unproject_position(_home._ball.global_position)


func _find_start() -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	return Vector2(_dice.randf_range(0.1, 0.9), _dice.randf_range(0.15, 0.95)) * screen


# --- The finger

func _slide(travel: Vector2) -> void:
	var screen := get_viewport().get_visible_rect().size
	var start := _find_start()
	for i in 30:  # the whole gesture is on the glass, and a small one does not start on « Jouer », the workshop or the tree: that is a tap, another screen opens
		if Rect2(Vector2.ZERO, screen).has_point(start + travel) and not (travel.length() < 30.0 and (_is_on_button(start) or _is_on_button(start + travel))):
			break
		start = _find_start()
	var steps := maxi(roundi(_dice.randf_range(GESTURE_S.x, GESTURE_S.y) * FRAMES_PER_S), 2)
	await _touch(start, true)
	if int(_options.panne):
		_home._go_to("ilot")
	for i in range(1, steps + 1):
		var event := InputEventScreenDrag.new()
		event.position = start + travel * i / steps
		Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
		await _wait(1.0 / FRAMES_PER_S)
	await _touch(start + travel, false)
	if int(_options.panne) and _has_card:
		_home._free_ball()


func _tap(at: Vector2) -> void:
	await _touch(at, true)
	await _wait(0.06)
	await _touch(at, false)


func _touch(at: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = is_pressed
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
	await _wait(1.0 / FRAMES_PER_S)


# --- What is watched at each picture

func _wait(duration_s: float) -> void:
	for i in maxi(roundi(duration_s * FRAMES_PER_S), 1):
		await get_tree().process_frame
		_frame += 1
		_watch()


func _watch() -> void:
	var has_card: bool = _home.place in Home.LEVELS and _home._sheet != null
	var is_rolled: bool = _home._ball._way != null
	if _home._is_sliding and _home._finger != -1:
		_slid_at = _frame
	if has_card and not _has_card:
		_openings += 1
		_card_at = _frame
		if _first_card < 0:
			_first_card = _frame
		if _home._finger != -1 and _was_down:  # down since the picture before: this one's finger came after the card
			_warn("la carte s'ouvre avec le doigt posé")
		if not is_rolled and not _home._ball.get_islet():  # sent there, its card rises 0.4 s before the ball ends its way
			_warn("la carte s'ouvre hors de l'îlot")
		if not is_rolled and _home._ball.speed.length() >= Home.REST_MPS:
			_warn("la carte s'ouvre sur une boule qui roule à %.2f m/s" % _home._ball.speed.length())
	elif _has_card and not has_card:
		if _frame - _slid_at > 2 and _options.joueur != "appuis":
			_warn("la carte se ferme sans geste")
		if (_frame - _card_at) / FRAMES_PER_S < SHORT_CARD_S:
			_warn("carte ouverte %.2f s seulement" % ((_frame - _card_at) / FRAMES_PER_S))
	_has_card = has_card
	_was_down = _home._finger != -1
	if _home._is_on_island() and not is_rolled and not has_card and not _home.get_node("AccueilBoutons/Jouer").is_visible_in_tree():
		_no_play += 1


func _warn(text: String) -> void:
	_alerts.append("ALERTE graine %d, %.2f s : %s, boule (%.2f ; %.2f)" % [_seed, _frame / FRAMES_PER_S, text, _home._ball._place.x, _home._ball._place.y])
