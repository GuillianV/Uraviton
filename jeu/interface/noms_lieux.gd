# The names of the places of the island, over the picture. They stay in the screen, even when their place is near its side.
class_name PlaceNames
extends Control

const FONT := TouchZone.FONT
const NAME_SIZE := 18
const NAME_LINE := 23.0
const NAME_EDGE := 7
const BUBBLE_SIZE := 16
const BUBBLE_HEIGHT := 38.0
const BUBBLE_SIDE := 15.0
const POINTER := 9.0
const MARGIN := 8.0
const TOP := 72.0  # under the wheel
const BOTTOM := 98.0  # over « Jouer »

## By place: the lines before the first finish, then after.
const LINES := {
	"atelier": [["Ici, ton atelier", "après une arrivée"], ["Ton atelier"]],
	"arbre": [["Tes hauts faits"], ["Tes hauts faits"]],
}
const BUBBLE_PLACE := "ilot"
const BUBBLE_TEXT := "Touche un îlot pour y jouer"

var _shown := {}  # place -> [where, stage]


func show_place(place: String, at: Vector2, stage: int) -> void:
	assert(place in LINES or place == BUBBLE_PLACE)
	if _shown.get(place) != [at, stage]:
		_shown[place] = [at, stage]
		queue_redraw()


func hide_place(place: String) -> void:
	_shown.erase(place)
	queue_redraw()


func _draw() -> void:
	for place: String in _shown:
		var at: Vector2 = _shown[place][0]
		if place == BUBBLE_PLACE:
			_draw_pointed_bubble(at)
		else:
			_draw_name(LINES[place][clampi(_shown[place][1], 0, 1)], at)


func _draw_name(lines: Array, at: Vector2) -> void:
	var width := 0.0
	for line: String in lines:
		width = maxf(width, _measure(line, NAME_SIZE))
	at.x = clampf(at.x, MARGIN + width / 2.0, size.x - MARGIN - width / 2.0)
	at.y = clampf(at.y, TOP + lines.size() * NAME_LINE, size.y - BOTTOM)
	for is_edge in [true, false]:  # the whole edge first: it never covers a letter
		for i in lines.size():
			var left := at + Vector2(-_measure(lines[i], NAME_SIZE) / 2.0, (i - lines.size()) * NAME_LINE + FONT.get_ascent(NAME_SIZE))
			if is_edge:
				draw_string_outline(FONT, left, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, NAME_EDGE, TouchZone.NIGHT)
			else:
				draw_string(FONT, left, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, TouchZone.CREAM)


## The bubble moves to stay in the screen, its point stays on the place.
func _draw_pointed_bubble(at: Vector2) -> void:
	at.y = clampf(at.y, TOP + BUBBLE_HEIGHT + POINTER, size.y - BOTTOM)
	var width := _measure(BUBBLE_TEXT, BUBBLE_SIZE) + 2.0 * BUBBLE_SIDE
	var middle := clampf(at.x + width / 2.0 - 31.0, MARGIN + width / 2.0, size.x - MARGIN - width / 2.0)
	var foot := at.y - POINTER
	draw_bubble(self, BUBBLE_TEXT, Vector2(middle, foot))
	var x := clampf(at.x, middle - width / 2.0 + 24.0, middle + width / 2.0 - 24.0)
	draw_colored_polygon([Vector2(x - POINTER, foot - 3.0), Vector2(x + POINTER, foot - 3.0), Vector2(x + POINTER, foot - 2.0), Vector2(x, at.y), Vector2(x - POINTER, foot - 2.0)], TouchZone.CREAM)
	draw_polyline([Vector2(x - POINTER, foot - 1.5), Vector2(x, at.y), Vector2(x + POINTER, foot - 1.5)], TouchZone.NIGHT, 2.0, true)


## foot: the middle of its lower side.
static func draw_bubble(on: Control, text: String, foot: Vector2) -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = TouchZone.CREAM
	plate.border_color = TouchZone.NIGHT
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(16)
	plate.corner_detail = 12
	var width := _measure(text, BUBBLE_SIZE)
	on.draw_style_box(plate, Rect2(foot.x - width / 2.0 - BUBBLE_SIDE, foot.y - BUBBLE_HEIGHT, width + 2.0 * BUBBLE_SIDE, BUBBLE_HEIGHT))
	var base := foot.y - BUBBLE_HEIGHT / 2.0 + (FONT.get_ascent(BUBBLE_SIZE) - FONT.get_descent(BUBBLE_SIZE)) / 2.0
	on.draw_string(FONT, Vector2(foot.x - width / 2.0, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, BUBBLE_SIZE, TouchZone.NIGHT)


static func _measure(text: String, text_size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
