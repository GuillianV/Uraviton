# The one setting of the smooth edges: 4x, FXAA or none. Both are cut only when the game cannot be played, once, and never come back.
# First with an invented clock, then in a real game that is really slow.
extends "res://tests/essai.gd"

const Smoothing := GameScreen.Smoothing
const SLOW_PICTURE_MS := 60
const LONGEST_REAL_S := 30.0  # the server may be busy

var _now_s := 100.0
var _journal := JournalReader.new()


func _ready() -> void:
	OS.add_logger(_journal)
	_check("à l'ouverture, le réglage choisi", _is_applied(GameScreen.SMOOTHING))
	for smoothing: int in [Smoothing.MSAA_4X, Smoothing.FXAA]:
		_check_invented(smoothing)
	GameScreen.smoothing = Smoothing.NONE
	_journal.lines.clear()
	_play(12.0, 20.0)
	_check("sans lissage : appliqué, rien à couper, rien à dire", _is_applied(Smoothing.NONE) and not _find_cuts())
	await _check_real()
	OS.remove_logger(_journal)
	_quit()


func _check_invented(smoothing: int) -> void:
	var title: String = Smoothing.find_key(smoothing)
	GameScreen.smoothing = smoothing
	_journal.lines.clear()
	_check("%s : appliqué, et lui seul" % title, _is_applied(smoothing))
	_play(60.0, 60.0)
	_play(30.0, 60.0)
	_check("%s, 60 puis 30 images par seconde : gardé" % title, _is_applied(smoothing))
	for i in 10:
		_play(12.0, 4.0)
		_play(60.0, 2.0)
	_check("%s, quatre secondes lentes, dix fois : gardé" % title, _is_applied(smoothing))
	for i in 10:
		_play(12.0, 3.0)
		_now_s += 6.0
	_check("%s, coupé par des arrêts de six secondes : gardé" % title, _is_applied(smoothing))
	_play(12.0, 20.0, false)
	_check("%s, lent hors d'une partie : gardé" % title, _is_applied(smoothing))
	_play(20.0, 4.0)
	_check("%s, quatre secondes à 20 : gardé" % title, _is_applied(smoothing) and not _find_cuts())
	_play(20.0, 2.5)
	_check("%s, six secondes à 20 : coupé" % title, _is_applied(Smoothing.NONE))
	_play(60.0, 60.0)
	_play(12.0, 20.0)
	_check("%s : jamais rallumé, dit une seule fois au journal (%s)" % [title, _find_cuts()], _is_applied(Smoothing.NONE) and _find_cuts().size() == 1 and _find_cuts()[0].x == 0 and absf(_find_cuts()[0].par_seconde - 20.0) <= 1.0)


## The game itself counts its pictures with the clock of the machine, as on a phone.
func _check_real() -> void:
	GameScreen.smoothing = Smoothing.FXAA
	GameScreen.is_pace_watched = true
	_journal.lines.clear()
	var game: Node3D = load("res://principal.tscn").instantiate()
	add_child(game)
	var began_ms := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began_ms < 7000:
		await _draw_slowly()
	_check("vraie partie lente, avant la première poussée : gardé", _is_applied(Smoothing.FXAA))
	game.get_node("Bille").push(Vector2(0, -20))
	began_ms = Time.get_ticks_msec()
	while GameScreen.smoothing != Smoothing.NONE and Time.get_ticks_msec() - began_ms < LONGEST_REAL_S * 1000.0:
		await _draw_slowly()
	var waited_s := (Time.get_ticks_msec() - began_ms) / 1000.0
	_check("vraie partie lente : coupé après %.1f s, %s" % [waited_s, _find_cuts()], _is_applied(Smoothing.NONE) and waited_s >= 5.0 and _find_cuts().size() == 1 and _find_cuts()[0].par_seconde < 25)


func _draw_slowly() -> void:
	OS.delay_msec(SLOW_PICTURE_MS)
	await get_tree().process_frame


func _play(fps: float, duration_s: float, is_playing := true) -> void:
	for i in roundi(fps * duration_s):
		_now_s += 1.0 / fps
		GameScreen.watch_pace(is_playing, _now_s)


func _is_applied(smoothing: int) -> bool:
	var is_4x := get_window().msaa_3d == Viewport.MSAA_4X
	var is_fxaa: bool = GameScreen._fxaa.visible
	return is_4x == (smoothing == Smoothing.MSAA_4X) and is_fxaa == (smoothing == Smoothing.FXAA)


## An « images » line without x is only the count of the images.
func _find_cuts() -> Array[Dictionary]:
	return _journal.find("images").filter(func(line: Dictionary) -> bool: return "x" in line)
