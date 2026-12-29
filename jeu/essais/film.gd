# The robot plays one whole game of the real game, touches the mast, then a finger taps « Recommencer » and swipes once.
# One image every 2 s (tous=0.2 to see the flights), then every 0.5 s after the arrival. Only these are drawn: the rest of the game takes no time.
# part=1/5: one image out of 5, to run 5 programs at once. They play the same game: the seed decides everything.
# xvfb-run -a godot --path jeu --rendering-method gl_compatibility --resolution 390x844 --fixed-fps 15 res://essais/film.tscn -- niveau=res://niveaux/tutoriel.json joueur=habitue graine=1 sortie=/tmp/f/1.jsonl photos=/tmp/f part=1/5
# 15 images per second at least: the engine does at most 8 physics steps per image.
extends "res://essais/robot.gd"

const TAP_S := 3.0  # after the arrival
const SWIPE_S := 5.0
const STOP_S := 7.0

const EVERY_AFTER_S := 0.5

var _after := 0
var _photos := ""
var _part := 0
var _parts := 1
var _count := 0
var _every_s := 2.0
var _next_s := 0.0


func _ready() -> void:
	super()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("photos="):
			_photos = argument.trim_prefix("photos=")
		elif argument.begins_with("part="):
			var words := argument.trim_prefix("part=").split("/")
			_part = int(words[0]) - 1
			_parts = int(words[1])
		elif argument.begins_with("tous="):
			_every_s = float(argument.trim_prefix("tous="))
	_changes.erase("photos")
	_changes.erase("part")
	_changes.erase("tous")
	RenderingServer.render_loop_enabled = false


func _process(_delta: float) -> void:
	var at_s := (_tick + _after) / float(TICKS_PER_S)
	if not _photos or not _game or at_s < _next_s:
		return
	_next_s = at_s + (EVERY_AFTER_S if _after else _every_s) - 0.01
	_count += 1
	if (_count - 1) % _parts != _part:
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/i%05.1f.png" % [_photos, at_s])
	RenderingServer.render_loop_enabled = false


func _end() -> void:
	_after += 1
	if _after == 1:
		_note("fin_de_partie", {"temps_affiche": _game._time_s, "finie": _game._is_finished}, _ball.global_position)
	if _after == int(TAP_S * TICKS_PER_S):
		_touch_screen(_get_button(), true)
	if _after == int((TAP_S + 0.1) * TICKS_PER_S):
		_touch_screen(_get_button(), false)
	if _after == int((SWIPE_S - 0.5) * TICKS_PER_S):
		_note("recommence", {"temps_affiche": _game._time_s, "finie": _game._is_finished, "resultat_visible": _game.get_node("Resultat").visible}, _ball.global_position)
	var step := _after - int(SWIPE_S * TICKS_PER_S)
	if step == 0:
		_touch_screen(Vector2(200, 600), true)
	elif step > 0 and step <= 20 and step % 2 == 0:
		var drag := InputEventScreenDrag.new()
		drag.position = _to_window(Vector2(200, 600 - 14 * step))
		Input.parse_input_event(drag)
	elif step == 22:
		_touch_screen(Vector2(200, 320), false)
	if _after == int(STOP_S * TICKS_PER_S):
		_note("repart", {"temps_affiche": _game._time_s, "v": _ball.linear_velocity.length()}, _ball.global_position)
		super._end()


func _get_button() -> Vector2:
	return _game.get_node("Resultat/Feuille/Recommencer").get_global_rect().get_center()


func _touch_screen(place: Vector2, is_down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = _to_window(place)
	touch.pressed = is_down
	Input.parse_input_event(touch)


## The events of the engine count in pixels of the window.
func _to_window(place: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * place
