# The smooth edges are cut only when the game cannot be played, once, and never come back.
extends Node

var _now_s := 100.0
var _failures := PackedStringArray()


func _ready() -> void:
	_check("les bords sont lissés à l'ouverture", _is_smooth())
	_play(60.0, 60.0)
	_play(30.0, 60.0)
	_check("60 puis 30 images par seconde : gardé", _is_smooth())
	for i in 10:
		_play(12.0, 4.0)
		_play(60.0, 2.0)
	_check("quatre secondes lentes, dix fois : gardé", _is_smooth())
	for i in 10:
		_play(12.0, 3.0)
		_now_s += 6.0
	_check("coupé par des arrêts de six secondes : gardé", _is_smooth())
	_play(12.0, 20.0, false)
	_check("lent hors d'une partie : gardé", _is_smooth())
	_play(20.0, 4.0)
	_check("quatre secondes à 20 : gardé", _is_smooth())
	_play(20.0, 2.5)
	_check("six secondes à 20 : coupé", not _is_smooth())
	_play(60.0, 60.0)
	_check("jamais rallumé", not _is_smooth())
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _play(fps: float, duration_s: float, is_playing := true) -> void:
	for i in roundi(fps * duration_s):
		_now_s += 1.0 / fps
		GameScreen.watch_pace(is_playing, _now_s)


func _is_smooth() -> bool:
	return get_window().msaa_3d == Viewport.MSAA_4X


func _check(rule: String, is_true: bool) -> void:
	print("oui : " if is_true else "NON : ", rule)
	if not is_true:
		_failures.append(rule)
