# A button: a round one with a drawing, or a long one with a word.
@tool
class_name TouchButton
extends TouchZone

enum Drawing { NONE, RESTART, SOUND, SETTINGS }

const STROKE := 3.5

@export var drawing := Drawing.NONE:
	set(value):
		drawing = value
		queue_redraw()
@export var text := "":
	set(value):
		text = value
		queue_redraw()
@export var text_size := 17
## Dark: the main button of a group, or a panel that is open.
@export var is_dark := false:
	set(value):
		is_dark = value
		queue_redraw()
## Off: the drawing is crossed out.
@export var is_off := false:
	set(value):
		is_off = value
		queue_redraw()


func _draw() -> void:
	var paper := NIGHT if is_dark else CREAM
	var ink := CREAM if is_dark else NIGHT
	if is_held:
		paper = YELLOW
		ink = NIGHT
	var middle := size / 2.0
	_draw_plate(Rect2(Vector2(2, 2), size - Vector2(4, 4)), paper, middle.y - 2.0, CREAM if is_dark else NIGHT)
	match drawing:
		Drawing.RESTART:
			draw_arc(middle, 11.0, deg_to_rad(-20), deg_to_rad(265), 32, ink, STROKE, true)
			_fill([middle + Vector2(-2, -17.5), middle + Vector2(-2, -4.5), middle + Vector2(8, -11)], ink)
		Drawing.SOUND:
			var left := middle + Vector2(-3, 0)
			_fill([left + Vector2(-11, -5), left + Vector2(-5, -5), left + Vector2(3, -12), left + Vector2(3, 12), left + Vector2(-5, 5), left + Vector2(-11, 5)], ink)
			if is_off:
				draw_line(left + Vector2(8, -5), left + Vector2(18, 5), ink, STROKE, true)
				draw_line(left + Vector2(8, 5), left + Vector2(18, -5), ink, STROKE, true)
			else:
				draw_arc(left + Vector2(3, 0), 7.0, deg_to_rad(-50), deg_to_rad(50), 12, ink, STROKE, true)
				draw_arc(left + Vector2(3, 0), 13.5, deg_to_rad(-50), deg_to_rad(50), 16, ink, STROKE, true)
		Drawing.SETTINGS:
			for line in 3:
				var y := middle.y + (line - 1) * 9.0
				draw_line(Vector2(middle.x - 13, y), Vector2(middle.x + 13, y), ink, 3.0, true)
				draw_circle(Vector2(middle.x + [6.0, -6.0, 3.0][line], y), 5.0, ink, true, -1.0, true)
	if text:
		var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		var base := middle.y + (FONT.get_ascent(text_size) - FONT.get_descent(text_size)) / 2.0
		draw_string(FONT, Vector2(middle.x - width / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, ink)


func _fill(points: PackedVector2Array, ink: Color) -> void:
	draw_colored_polygon(points, ink)
	points.append(points[0])
	draw_polyline(points, ink, 1.0, true)
