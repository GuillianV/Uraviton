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
const GAP := 6.0  # between two names

## By place: the lines before the first finish, then after.
const LINES := {
	"atelier": [["Ici, ton atelier", "après une arrivée"], ["Ton atelier"]],
	"arbre": [["Tes hauts faits"], ["Tes hauts faits"]],
}
const BUBBLE_PLACE := "ilot"
const BUBBLE_TEXT := "Touche un îlot pour y jouer"

var _shown := {}  # place -> [where, stage]
var _shifts := {}  # place -> how far it is moved, not to touch the others


func show_place(place: String, at: Vector2, stage: int) -> void:
	assert(place in LINES or place == BUBBLE_PLACE)
	if _shown.get(place) != [at, stage]:
		_shown[place] = [at, stage]
		_keep_apart()


func hide_place(place: String) -> void:
	_shown.erase(place)
	_keep_apart()


func get_shift(place: String) -> Vector2:
	return _shifts.get(place, Vector2.ZERO)


## In the order of the list, each name goes to the nearest free place. A name that touches no other stays over its place.
func _keep_apart() -> void:
	_shifts.clear()
	var taken: Array[Rect2] = []
	for place: String in [BUBBLE_PLACE] + LINES.keys():
		if place in _shown:
			var box := _get_box(place)
			var free := _find_free(box, taken)
			_shifts[place] = free - box.position
			taken.append(Rect2(free, box.size).grow(GAP))
	queue_redraw()


func _find_free(box: Rect2, taken: Array[Rect2]) -> Vector2:
	var lefts: Array[float] = [box.position.x]
	var tops: Array[float] = [box.position.y]
	for other in taken:
		lefts.append_array([other.position.x - box.size.x, other.end.x])
		tops.append_array([other.position.y - box.size.y, other.end.y])
	var screen := Rect2(MARGIN, TOP, size.x - 2.0 * MARGIN, size.y - TOP - BOTTOM)
	var found := box.position
	var nearest := INF
	for left in lefts:
		for top in tops:
			var at := Rect2(Vector2(left, top), box.size)
			var way := at.position.distance_to(box.position)
			if way < nearest and (way == 0.0 or screen.encloses(at)) and not taken.any(func(other: Rect2) -> bool: return other.intersects(at)):
				nearest = way
				found = at.position
	return found


## What is written, once it is held in the screen.
func _get_box(place: String) -> Rect2:
	var at: Vector2 = _shown[place][0]
	if place == BUBBLE_PLACE:
		var foot := _hold_bubble(at)
		var bubble := Vector2(_measure(BUBBLE_TEXT, BUBBLE_SIZE) + 2.0 * BUBBLE_SIDE, BUBBLE_HEIGHT + POINTER)
		return Rect2(foot.x - bubble.x / 2.0, foot.y - BUBBLE_HEIGHT, bubble.x, bubble.y)
	var lines := _get_lines(place)
	var name_size := Vector2(_measure_widest(lines), lines.size() * NAME_LINE)
	return Rect2(_hold_name(lines, at) - Vector2(name_size.x / 2.0, name_size.y), name_size)


func _get_lines(place: String) -> Array:
	return LINES[place][clampi(_shown[place][1], 0, 1)]


func _draw() -> void:
	for place: String in _shown:
		var at: Vector2 = _shown[place][0]
		if place == BUBBLE_PLACE:
			_draw_pointed_bubble(at)
		else:
			var lines := _get_lines(place)
			_draw_name(lines, _hold_name(lines, at) + get_shift(place))


func _hold_name(lines: Array, at: Vector2) -> Vector2:
	var width := _measure_widest(lines)
	return Vector2(clampf(at.x, MARGIN + width / 2.0, size.x - MARGIN - width / 2.0), clampf(at.y, TOP + lines.size() * NAME_LINE, size.y - BOTTOM))


func _measure_widest(lines: Array) -> float:
	var width := 0.0
	for line: String in lines:
		width = maxf(width, _measure(line, NAME_SIZE))
	return width


## at: the middle of its lower side.
func _draw_name(lines: Array, at: Vector2) -> void:
	for is_edge in [true, false]:  # the whole edge first: it never covers a letter
		for i in lines.size():
			var left := at + Vector2(-_measure(lines[i], NAME_SIZE) / 2.0, (i - lines.size()) * NAME_LINE + FONT.get_ascent(NAME_SIZE))
			if is_edge:
				draw_string_outline(FONT, left, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, NAME_EDGE, TouchZone.NIGHT)
			else:
				draw_string(FONT, left, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, TouchZone.CREAM)


## The bubble moves to stay in the screen, its point stays on the place.
func _draw_pointed_bubble(at: Vector2) -> void:
	var width := _measure(BUBBLE_TEXT, BUBBLE_SIZE) + 2.0 * BUBBLE_SIDE
	var held := _hold_bubble(at)
	var middle := held.x
	var foot := held.y
	at.y = foot + POINTER
	draw_bubble(self, BUBBLE_TEXT, Vector2(middle, foot))
	var x := clampf(at.x, middle - width / 2.0 + 24.0, middle + width / 2.0 - 24.0)
	draw_colored_polygon([Vector2(x - POINTER, foot - 3.0), Vector2(x + POINTER, foot - 3.0), Vector2(x + POINTER, foot - 2.0), Vector2(x, at.y), Vector2(x - POINTER, foot - 2.0)], TouchZone.CREAM)
	draw_polyline([Vector2(x - POINTER, foot - 1.5), Vector2(x, at.y), Vector2(x + POINTER, foot - 1.5)], TouchZone.NIGHT, 2.0, true)


## The middle of its lower side, without the point.
func _hold_bubble(at: Vector2) -> Vector2:
	var width := _measure(BUBBLE_TEXT, BUBBLE_SIZE) + 2.0 * BUBBLE_SIDE
	return Vector2(clampf(at.x + width / 2.0 - 31.0, MARGIN + width / 2.0, size.x - MARGIN - width / 2.0), clampf(at.y, TOP + BUBBLE_HEIGHT + POINTER, size.y - BOTTOM) - POINTER)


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
