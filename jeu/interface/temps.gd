# A time in large digits: 1:59,9. Each digit has the same place, so the others do not move when one changes.
class_name TimeDigits
extends Control

const FONT := TouchZone.FONT
const DIGITS := "0123456789"
const ROUNDING := 0.0001  # 2.3 is written 2.2999 by the machine

@export var text_size := 38
@export var ink := TouchZone.CREAM
## The edge around the digits, in pixels. 0 = none.
@export var edge := 0
@export var alignment := HORIZONTAL_ALIGNMENT_CENTER

var _written := "0:00,0"


## Tenths are cut, not rounded: the screen never shows more than the real time.
static func write(time_s: float) -> String:
	var tenths := count_tenths(time_s)
	return "%d:%02d,%d" % [tenths / 600, tenths / 10 % 60, tenths % 10]


static func count_tenths(time_s: float) -> int:
	return floori(maxf(time_s, 0.0) * 10.0 + ROUNDING)


func show_time(time_s: float) -> void:
	var written := write(time_s)
	if written != _written:
		_written = written
		queue_redraw()


func _draw() -> void:
	var widest := 0.0  # all the digits have the width of the widest one
	for digit in DIGITS:
		widest = maxf(widest, _measure(digit))
	var lefts: Array[float] = []
	var width := 0.0
	for letter in _written:
		var own := _measure(letter)
		var place := widest if letter in DIGITS else own
		lefts.append(width + (place - own) / 2.0)
		width += place
	var from := Vector2(0.0 if alignment == HORIZONTAL_ALIGNMENT_LEFT else (size.x - width) / 2.0, (size.y + FONT.get_ascent(text_size) - FONT.get_descent(text_size)) / 2.0)
	if edge > 0:  # the whole edge first, so that it never covers the digit before
		for i in lefts.size():
			draw_string_outline(FONT, from + Vector2(lefts[i], 0.0), _written[i], HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, edge, TouchZone.NIGHT)
	for i in lefts.size():
		draw_string(FONT, from + Vector2(lefts[i], 0.0), _written[i], HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)


func _measure(letter: String) -> float:
	return FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
