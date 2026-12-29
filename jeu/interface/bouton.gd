# A button: a round one with a drawing, or a long one with words. A round one can have its word below, and the word answers to the finger too.
@tool
class_name TouchButton
extends TouchZone

enum Drawing { NONE, RESTART, SOUND, SETTINGS, ISLAND, GEAR }

const STROKE := 3.5
const GAP := 10.0  # between a drawing and its word
const DRAWING_WIDTH := 32.0
const SIDE := 28.0
const CAPTION_PLATE := 62.0
const CAPTION_SIZE := 15

@export var drawing := Drawing.NONE:
	set(value):
		drawing = value
		queue_redraw()
@export var text := "":
	set(value):
		text = value
		queue_redraw()
@export var text_size := 17
## A second word, smaller, at the right end. The first one then goes to the left end.
@export var side_text := "":
	set(value):
		side_text = value
		queue_redraw()
## A word under a round button: the round is at the top of the zone, the word at the bottom.
@export var caption := ""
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
	var plate := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	if caption:
		plate = Rect2((size.x - CAPTION_PLATE) / 2.0, 0.0, CAPTION_PLATE, CAPTION_PLATE)
		_write(caption, Vector2(size.x / 2.0, size.y - 9.0), CAPTION_SIZE, NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_plate(plate, paper, plate.size.y / 2.0, CREAM if is_dark else NIGHT)
	var middle := plate.get_center()
	if not text:
		_draw_drawing(middle, ink)
	elif side_text:
		_write(text, Vector2(SIDE, middle.y), text_size, ink)
		_write(side_text, Vector2(size.x - SIDE, middle.y), 18, ink, HORIZONTAL_ALIGNMENT_RIGHT)
	elif drawing:
		var left := middle.x - (DRAWING_WIDTH + GAP + _measure(text, text_size)) / 2.0
		_draw_drawing(Vector2(left + DRAWING_WIDTH / 2.0, middle.y), ink)
		_write(text, Vector2(left + DRAWING_WIDTH + GAP, middle.y), text_size, ink)
	else:
		_write(text, middle, text_size, ink, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_drawing(middle: Vector2, ink: Color) -> void:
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
		Drawing.ISLAND:
			var ground := PackedVector2Array()
			for step in 13:
				var angle := PI + PI * step / 12.0
				ground.append(middle + Vector2(cos(angle) * 16.0, 8.5 + sin(angle) * 8.0))
			_fill(ground, ink)
			draw_line(middle + Vector2(1, 2), middle + Vector2(1, -9), ink, STROKE, true)
			draw_circle(middle + Vector2(1, -11), 6.0, ink, true, -1.0, true)
			draw_circle(middle + Vector2(-4.5, -7.5), 4.3, ink, true, -1.0, true)
			draw_circle(middle + Vector2(6.5, -7.5), 4.3, ink, true, -1.0, true)
			var wave := PackedVector2Array()
			for step in 25:
				wave.append(middle + Vector2(-15.0 + step * 1.25, 14.0 - 1.5 * sin(step * TAU / 12.0)))
			draw_polyline(wave, ink, 3.0, true)
		Drawing.GEAR:
			draw_circle(middle, 7.5, ink, false, 5.0, true)
			for tooth in 8:
				var way := Vector2.from_angle(tooth * TAU / 8.0)
				draw_line(middle + way * 8.5, middle + way * 14.0, ink, 4.5, true)


func _fill(points: PackedVector2Array, ink: Color) -> void:
	draw_colored_polygon(points, ink)
	points.append(points[0])
	draw_polyline(points, ink, 1.0, true)
