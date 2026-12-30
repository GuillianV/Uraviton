# The list of the feats, level by level in the order of the chain. With many levels, a rail at the right: the thumb goes down it, the name of the level shows beside, the list follows.
extends Sheet

const TOP := 58.0
const ROW := 52.0  # 48 pixels of a phone 360 wide
const HEAD := 36.0
const SHORT_ROW := 48.0
const SHORT_HEAD := 34.0
const LINE := Color("e6d8b6")
const ICON_X := 32.0
const TEXT_X := 55.0
const RAIL_X := 367.0
const RAIL_TOP := 44.0
const RAIL_BOTTOM := 34.0
const STROKE := 3.0
const GAP := 8.0  # above the button
const FEW_LEVELS := 4  # no rail for so few

var groups: Array = []  # {name, feats, y}
var scroll := 0.0
var held_group := -1  # the finger is on the rail
var held_feat := ""

var _words := {}
var _row := ROW
var _head := HEAD
var _total := 0.0


## list: as in hauts_faits.json.
func show_list(list: Array, words: Dictionary) -> void:
	_words = words
	_row = SHORT_ROW if GameScreen.is_lying() else ROW
	_head = SHORT_HEAD if GameScreen.is_lying() else HEAD
	var order: Array = FeatIcons.KINDS.values().reduce(func(all: Array, kind: Array) -> Array: return all + kind, [])
	_total = 0.0
	for group: Dictionary in list:
		var feats: Array = group.feats.duplicate()
		feats.sort_custom(func(a: String, b: String) -> bool: return order.find(a) < order.find(b))
		groups.append({"name": words.words.group_anywhere if group.group == "group_anywhere" else group.group, "feats": feats, "y": _total})
		_total += _head + feats.size() * _row
	var room := get_viewport().get_visible_rect().size.y - BUTTONS_HEIGHT - TOP
	_main.hide()
	_open(TOP + minf(_total + GAP, room), 0.0)


func get_view_height() -> float:
	return height - BUTTONS_HEIGHT - TOP - GAP


func get_stroke() -> float:
	return get_view_height() - 140.0


func get_row_y(group: int, feat: String) -> float:
	return groups[group].y + _head + groups[group].feats.find(feat) * _row


func go_to(y: float) -> void:
	scroll = clampf(y, 0.0, maxf(_total - get_view_height(), 0.0))
	_paper.queue_redraw()


func find_group(name: String) -> int:
	return groups.find_custom(func(group: Dictionary) -> bool: return group.name == name)


func get_rail_point(group: int) -> Vector2:
	return Vector2(RAIL_X, lerpf(RAIL_TOP, height - RAIL_BOTTOM, group / float(groups.size() - 1)))


func get_row_point(group: int, feat: String) -> Vector2:
	return Vector2(210.0, TOP + get_row_y(group, feat) + _row / 2.0 - scroll)


func get_place() -> Vector2:
	return _paper.position


## For the 600: the gestures from the open list to the detail, with the rail or without. The list moves as much as the thumb, get_stroke() each time: no throw is counted.
func count_gestures(has_rail: bool) -> Array[int]:
	var counts: Array[int] = []
	var view := get_view_height()
	for i in groups.size():
		var start: float = clampf(groups[i].y, 0.0, _total - view) if has_rail else 0.0
		for feat: String in groups[i].feats:
			var bottom := get_row_y(i, feat) + _row
			var strokes := ceili(maxf(bottom - start - view, 0.0) / get_stroke())
			var direct := ceili(maxf(bottom - view, 0.0) / get_stroke())
			counts.append(mini(strokes + 1, direct) + 1 if has_rail else direct + 1)
	return counts


func _draw_content() -> void:
	var has_rail := groups.size() > FEW_LEVELS
	var right := RAIL_X - 25.0 if has_rail else _paper.size.x
	var current := 0
	for i in groups.size():
		var y: float = TOP + groups[i].y - scroll
		if groups[i].y <= scroll:
			current = i
		if y + _head + groups[i].feats.size() * _row < TOP or y > height:
			continue
		for row in groups[i].feats.size():
			var feat: String = groups[i].feats[row]
			var middle: float = y + _head + (row + 0.5) * _row
			if middle < TOP - _row or middle > height:
				continue
			var is_held := feat == held_feat and i == find_held_group()
			if is_held:
				_paper.draw_rect(Rect2(0.0, middle - _row / 2.0, right, _row), TouchZone.YELLOW)
			elif row > 0:
				_paper.draw_rect(Rect2(TEXT_X, middle - _row / 2.0, right - TEXT_X - (0.0 if has_rail else SIDE), 1.0), LINE)
			FeatIcons.draw(_paper, feat, Vector2(ICON_X, middle), 16.0, TouchZone.CREAM if is_held else TouchZone.YELLOW)
			_paper._write(get_text(feat), Vector2(TEXT_X, middle), TEXT_SIZE)
		_draw_head(i, y, right)
	if scroll > 0.0:
		var next: float = groups[current + 1].y - scroll - _head if current + 1 < groups.size() else 0.0
		_draw_head(current, TOP + minf(next, 0.0), right)
	_paper.draw_rect(Rect2(0.0, 0.0, _paper.size.x, TOP), TouchZone.CREAM)
	_paper.draw_rect(Rect2(0.0, height - BUTTONS_HEIGHT - GAP, _paper.size.x, BUTTONS_HEIGHT + GAP), TouchZone.CREAM)
	if _total > get_view_height():
		_paper.draw_rect(Rect2(0.0, height - BUTTONS_HEIGHT - GAP, right, 2.0), LINE)
	_paper._write(_words.words.feats_title, Vector2(SIDE, 31.0), TITLE_SIZE)
	if has_rail:
		_draw_rail(held_group if held_group >= 0 else current)
	if held_group >= 0:
		_draw_bubble()


func find_held_group() -> int:
	for i in groups.size():
		if held_feat in groups[i].feats and groups[i].y <= scroll + 1.0 and groups[i].y + _head + groups[i].feats.size() * _row > scroll:
			return i
	return -1


func get_text(feat: String) -> String:
	for line: Dictionary in _words.examples_level + _words.examples_anywhere:
		if line.id == feat:
			return line.text
	return ""


func _draw_head(group: int, y: float, right: float) -> void:
	_paper.draw_rect(Rect2(0.0, y, right, _head), LINE)
	_paper._write(groups[group].name, Vector2(SIDE, y + _head / 2.0), 20)


func _draw_rail(current: int) -> void:
	_paper.draw_line(get_rail_point(0), get_rail_point(groups.size() - 1), TouchZone.SAND, 3.0, true)
	for i in groups.size():
		_paper.draw_circle(get_rail_point(i), 4.0, TouchZone.SAND.darkened(0.25), true, -1.0, true)
	var at := get_rail_point(current)
	_paper._draw_plate(Rect2(at - Vector2(16, 23), Vector2(32, 46)), TouchZone.YELLOW if held_group >= 0 else TouchZone.CREAM, 16.0, TouchZone.NIGHT)
	for way: float in [-1.0, 1.0]:
		_paper.draw_polyline(PackedVector2Array([at + Vector2(-6, 6 * way), at + Vector2(0, 12 * way), at + Vector2(6, 6 * way)]), TouchZone.NIGHT, STROKE, true)


## The level under the thumb, with its neighbours, where the thumb hides nothing.
func _draw_bubble() -> void:
	var size := Vector2(262.0, 116.0)
	var y := clampf(get_rail_point(held_group).y - 20.0, size.y / 2.0 + 8.0, height - size.y / 2.0 - 8.0)
	var plate := Rect2(Vector2(RAIL_X - 40.0 - size.x, y - size.y / 2.0), size)
	_paper._draw_plate(plate, TouchZone.NIGHT, 20.0, TouchZone.CREAM)
	for step in [-1, 0, 1]:
		var i: int = held_group + step
		if i >= 0 and i < groups.size():
			_paper._write(groups[i].name, Vector2(plate.get_center().x, y + step * 36.0), 26 if step == 0 else 17, TouchZone.CREAM if step == 0 else TouchZone.SAND, HORIZONTAL_ALIGNMENT_CENTER)
