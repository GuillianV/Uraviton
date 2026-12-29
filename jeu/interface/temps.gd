# A time in large digits: 1:59,9. Each digit has the same place, so the others do not move when one changes.
class_name TimeDigits
extends Control

const FONT := preload("res://interface/vegur_gras.otf")
const DIGITS := "0123456789"
const ROUNDING := 0.0001  # 2.3 is written 2.2999 by the machine

@export var text_size := 38
@export var ink := Color("f7edd6")
## The edge around the digits, in pixels. 0 = none.
@export var edge := 0
@export var edge_colour := Color("0d1f38")

var _written := "0:00,0"


## Tenths are cut, not rounded: the screen never shows more than the real time.
static func write(time_s: float) -> String:
	var tenths := floori(maxf(time_s, 0.0) * 10.0 + ROUNDING)
	return "%d:%02d,%d" % [tenths / 600, tenths / 10 % 60, tenths % 10]


func show_time(time_s: float) -> void:
	var written := write(time_s)
	if written != _written:
		_written = written
		queue_redraw()


func _draw() -> void:
	var cell := 0.0
	for digit in DIGITS:
		cell = maxf(cell, _measure(digit))
	var width := 0.0
	for letter in _written:
		width += cell if letter in DIGITS else _measure(letter)
	var base := (size.y + FONT.get_ascent(text_size) - FONT.get_descent(text_size)) / 2.0
	# The whole edge first, so that it never covers the digit before.
	for is_edge in [true, false]:
		var left := (size.x - width) / 2.0
		for letter in _written:
			var place := cell if letter in DIGITS else _measure(letter)
			var at := Vector2(left + (place - _measure(letter)) / 2.0, base)
			if not is_edge:
				draw_string(FONT, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)
			elif edge > 0:
				draw_string_outline(FONT, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, edge, edge_colour)
			left += place


func _measure(letter: String) -> float:
	return FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
