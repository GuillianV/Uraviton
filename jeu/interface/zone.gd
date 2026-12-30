# A zone that keeps the finger pressed on it: that finger never pushes the ball, even when it slides out.
# A driving gesture that crosses the zone does nothing here. Several zones and the ball can each have their own finger.
class_name TouchZone
extends Control

const NIGHT := Color("0d1f38")
const CREAM := Color("f7edd6")
const SAND := Color("d9c9a3")
const YELLOW := Color("f2b71f")
const FONT := preload("res://interface/vegur_gras.otf")

const TAP_SLIP := 24.0  # a finger that slides further than this was driving, it did not tap

signal tapped

var is_held := false

var _finger := -1
var _pressed_at := Vector2.ZERO


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE  # the mouse that Godot makes from the first finger is not used


## Before the ball, which listens to what nobody took.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		if _finger == -1 and is_visible_in_tree() and _has(event):
			_finger = event.index
			_pressed_at = event.position
			_hold(true)
			_follow(make_input_local(event).position)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == _finger:
		_finger = -1
		_hold(false)
		get_viewport().set_input_as_handled()
		if _has(event) and is_visible_in_tree() and not event.canceled and event.position.distance_to(_pressed_at) < TAP_SLIP:
			tapped.emit()
	elif event is InputEventScreenDrag and event.index == _finger:
		_hold(_has(event))
		_follow(make_input_local(event).position)
		get_viewport().set_input_as_handled()


## Where the finger is, for a zone that slides.
func _follow(_place: Vector2) -> void:
	pass


func _hold(is_inside: bool) -> void:
	if is_inside != is_held:
		is_held = is_inside
		queue_redraw()


func _has(event: InputEvent) -> bool:
	return Rect2(Vector2.ZERO, size).has_point(make_input_local(event).position)


func _draw_plate(place: Rect2, colour: Color, radius: float, border := Color.TRANSPARENT) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = colour
	plate.set_corner_radius_all(roundi(radius))
	plate.corner_detail = 12
	if border.a > 0.0:
		plate.border_color = border
		plate.set_border_width_all(2)
	draw_style_box(plate, place)


## One line of text. at: its left end, middle or right end, at half its height.
func _write(text: String, at: Vector2, text_size: int, ink := NIGHT, alignment := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if alignment == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= _measure(text, text_size) / 2.0
	elif alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		at.x -= _measure(text, text_size)
	at.y += (FONT.get_ascent(text_size) - FONT.get_descent(text_size)) / 2.0
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)


func _measure(text: String, text_size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
