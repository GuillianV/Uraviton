# The names of the places of the island, over the picture. They stay in the screen, even when their place is near its side.
class_name PlaceNames
extends Control

const FONT := TouchZone.FONT
const NAME_SIZE := 18
const NAME_LINE := 23.0
const NAME_EDGE := 7
const MARGIN := 8.0
const TOP := 72.0  # under the wheel
const BOTTOM := 98.0  # over « Jouer »
const GAP := 16.0  # between two names

## place -> its text
const NAMES := {"atelier": "place_workshop", "arbre": "place_tree", "amis": "place_friends"}

var _shown := {}  # place -> where
var _shifts := {}  # place -> how far it is moved, not to touch the others


func show_place(place: String, at: Vector2) -> void:
	assert(place in NAMES)
	if _shown.get(place) != at:
		_shown[place] = at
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
	for place: String in NAMES:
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
	var name_size := Vector2(_measure(Texts.read(NAMES[place]), NAME_SIZE), NAME_LINE)
	return Rect2(_hold_name(place) - Vector2(name_size.x / 2.0, name_size.y), name_size)


func _draw() -> void:
	for place: String in _shown:
		_draw_name(Texts.read(NAMES[place]), _hold_name(place) + get_shift(place))


func _hold_name(place: String) -> Vector2:
	var at: Vector2 = _shown[place]
	var width := _measure(Texts.read(NAMES[place]), NAME_SIZE)
	return Vector2(clampf(at.x, MARGIN + width / 2.0, size.x - MARGIN - width / 2.0), clampf(at.y, TOP + NAME_LINE, size.y - BOTTOM))


## at: the middle of its lower side.
func _draw_name(text: String, at: Vector2) -> void:
	var left := at + Vector2(-_measure(text, NAME_SIZE) / 2.0, FONT.get_ascent(NAME_SIZE) - NAME_LINE)
	draw_string_outline(FONT, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, NAME_EDGE, TouchZone.NIGHT)
	draw_string(FONT, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE, TouchZone.CREAM)


static func _measure(text: String, text_size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
