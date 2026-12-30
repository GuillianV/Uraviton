# The sheet of the book: the feats that the player has, level by level, and nothing about the others. Touching a row opens its detail on the same paper; « Retour » then gives the list back, at the same row.
# With many levels, a rail on the right: the list follows the finger from level to level, a bubble says the name, and the finger that leaves chooses.
# Every colour and size is in style.gd. How to use it: docs/developpeur/accueil.md.
extends Sheet

const TIMED: Array[String] = ["minute"]  # those whose detail shows the best time of their level
const SCROLL_SLIP := 10.0  # a finger that slides further moves the list, it does not choose a row
const LARGEST_COVERED := 0.8  # of the screen: the camera keeps the book in the rest, even under a long list
# The list goes on after a throw
const SPEED_SHARE := 0.4  # of the speed of one picture in the one that is kept
const SLOWING := 4.0  # per second
const SLOWEST := 20.0  # pixels per second
const NO_ROW := Vector2i(-1, -1)

var _memory: GameMemory
var _level_names := {}
var _groups: Array = []  # {name, rows: [{feat, text, icon}], y: from the top of the list}
var _row_height := Style.ROW_HEIGHT
var _head_height := Style.LEVEL_HEIGHT
var _total := 0.0  # height of the whole list
var _scroll := 0.0
var _held_row := NO_ROW  # its group, its place in it
var _chosen := -1  # the group asked for: near the end, the list can not bring it to the top
var _detail := {}  # what the open detail writes: {icon, lines, level, day, best, ball}. Empty: the list
var _is_switching := false  # between the list and the detail, the buttons stay in place

var _pressed_y := 0.0
var _pressed_scroll := 0.0
var _is_scrolling := false
var _was_thrown := false  # the finger came down to stop the list
var _speed := 0.0
var _last_scroll := 0.0

@onready var _rows: SlideZone = $Papier/Lignes
@onready var _rail: SlideZone = $Papier/Barre
@onready var _uravi: UraviPicture = $Papier/Uravi


func _ready() -> void:
	super()
	_uravi.size = Vector2.ONE * Style.DETAIL_BALL_WIDTH
	_rows.pressed.connect(_press_rows)
	_rows.slid.connect(_slide_rows)
	_rows.tapped.connect(_tap_row)
	_rows.let_go.connect(_leave_rows)
	_rail.pressed.connect(_press_rail)
	_rail.slid.connect(_slide_rail)
	_rail.let_go.connect(_leave_rail)


## level_names: number of the level -> its name. Opens at the level of the last feat obtained.
func show_feats(memory: GameMemory, level_names: Dictionary) -> void:
	_memory = memory
	_level_names = level_names
	var by_level := {}
	for feat: String in Feats.ALL:  # its order is the one of the rows
		if feat in memory.feats:
			by_level.get_or_add(Feats.ALL[feat].level, []).append({"feat": feat, "text": Texts.read(Feats.ALL[feat].text), "icon": Feats.ALL[feat].icon})
	var levels := by_level.keys()
	levels.sort()  # ANY_LEVEL is first
	var groups := levels.map(func(level: int) -> Dictionary: return {"name": Texts.read("group_anywhere") if level == Feats.ANY_LEVEL else level_names[level], "rows": by_level[level]})
	show_groups(groups, levels.find(Feats.ALL[memory.feats.back()].level) if memory.feats else -1)


## groups: [{name, rows: [{feat, text, icon}]}]. first: the one to open at.
func show_groups(groups: Array, first: int) -> void:
	_groups = groups
	_is_switching = false
	_measure_rows()
	_set_list()
	_go_to_group(first)
	_open(height - BUTTONS_HEIGHT, 0.0)


func go_back() -> void:
	if _detail and not _is_deaf:
		_set_list()
		_switch()
	else:
		super()


func close() -> void:
	if visible:
		height = -_paper.offset_top  # it may be on its way between the list and the detail
	_is_switching = false
	super()


# --- What is open

func _set_list() -> void:
	_detail = {}
	depth = 1
	height = Style.LIST_TOP + minf(_total + Style.LIST_END_GAP, _get_list_room()) + BUTTONS_HEIGHT
	_back.drawing = TouchButton.Drawing.ISLAND
	_uravi.hide()
	_rows.show()
	_rows.position = Vector2(0.0, Style.LIST_TOP)
	_rows.size = Vector2(_get_rows_width(), _get_view_height())
	_rail.visible = _has_rail()
	_rail.position = Vector2(_paper.size.x - Style.RAIL_TOUCH_WIDTH, 0.0)
	_rail.size = Vector2(Style.RAIL_TOUCH_WIDTH, height)
	_set_scroll(_scroll)


func _show_detail(feat: String) -> void:
	var table: Dictionary = Feats.ALL[feat]
	var info := _memory.feat_info(feat)
	var level: int = table.level if table.level != Feats.ANY_LEVEL else info.get("level", Feats.ANY_LEVEL)
	var times: Array = _memory.best_times(level) if feat in TIMED else []
	_detail = {
		"icon": table.icon,
		"lines": FeatCard.cut(Texts.read(table.text), Style.DETAIL_TEXT_SIZE, GameScreen.WIDTH - Style.DETAIL_TEXT_X - SIDE),
		"level": _level_names.get(level, ""),
		"day": DayWords.write(info.get("day", ""), Time.get_date_string_from_system()),
		"best": TimeDigits.write(times[0].time_s) if times else "",
		"ball": table.ball,
	}
	depth = 2
	_speed = 0.0
	_back.drawing = TouchButton.Drawing.ARROW
	_rows.hide()
	_rail.hide()
	var bottom := _get_facts_y()
	if _detail.level or _detail.day:
		bottom += Style.DETAIL_PLACE_HEIGHT
	if _detail.best:
		bottom += Style.DETAIL_BEST_HEIGHT
	_uravi.visible = _detail.ball != ""
	if _detail.ball:
		_uravi.position = Vector2(_paper.size.x - SIDE - Style.DETAIL_BALL_WIDTH, bottom + (Style.DETAIL_BALL_HEIGHT - Style.DETAIL_BALL_WIDTH) / 2.0)
		_uravi.show_ball(_detail.ball)
		bottom += Style.DETAIL_BALL_HEIGHT
	height = bottom + Style.DETAIL_END_GAP + BUTTONS_HEIGHT
	_switch()


## What is written changes at once, the paper takes its new height.
func _switch() -> void:
	_is_switching = true
	_open(height - BUTTONS_HEIGHT, 0.0)


func _place(shown: float) -> void:
	super(shown)
	if _is_switching:
		_paper.offset_bottom = 0.0


func _get_covered_height() -> float:
	return minf(-_paper.offset_top if _is_switching else height, LARGEST_COVERED * get_viewport().get_visible_rect().size.y)


## The phone was folded or turned, or its browser hid its bars: the list keeps its place.
func _lay_out() -> void:
	super()
	if not visible or _is_deaf:
		return
	var share := _scroll / _total
	_measure_rows()
	_scroll = share * _total
	if not _detail:
		_set_list()
	_move.kill()
	_place(height)
	_paper.queue_redraw()


# --- The places of the list

func _measure_rows() -> void:
	_row_height = Style.ROW_HEIGHT_LYING if GameScreen.is_lying() else Style.ROW_HEIGHT
	_head_height = Style.LEVEL_HEIGHT_LYING if GameScreen.is_lying() else Style.LEVEL_HEIGHT
	_total = 0.0
	for group: Dictionary in _groups:
		group.y = _total
		_total += _head_height + group.rows.size() * _row_height


## From the title to the buttons, when the paper covers the whole screen.
func _get_list_room() -> float:
	return get_viewport().get_visible_rect().size.y - BUTTONS_HEIGHT - Style.LIST_TOP


## What is seen of the list at once.
func _get_view_height() -> float:
	return minf(_total, _get_list_room() - Style.LIST_END_GAP)


func _has_rail() -> bool:
	return _groups.size() >= Style.RAIL_LEVELS_MIN


func _get_rows_width() -> float:
	return Style.RAIL_X - Style.RAIL_ROOM if _has_rail() else _paper.size.x


func _get_rail_y(group: int, paper_height: float) -> float:
	return lerpf(Style.RAIL_TOP, paper_height - Style.RAIL_BOTTOM, group / float(_groups.size() - 1))


## The one whose name is at the top.
func _get_group() -> int:
	var found := 0
	for i in _groups.size():
		if _groups[i].y <= _scroll:
			found = i
	return found


## place: from the corner of _rows. NO_ROW on the name of a level.
func _find_row(place: Vector2) -> Vector2i:
	var group := _get_group()
	if _scroll > 0.0 and place.y < _head_height:
		return NO_ROW
	var y := place.y + _scroll
	while group + 1 < _groups.size() and _groups[group + 1].y <= y:
		group += 1
	var row := floori((y - _groups[group].y - _head_height) / _row_height)
	return Vector2i(group, row) if row >= 0 and row < _groups[group].rows.size() else NO_ROW


func _set_scroll(y: float) -> void:
	_scroll = clampf(y, 0.0, maxf(_total - _get_view_height(), 0.0))
	_paper.queue_redraw()


func _go_to_group(group: int) -> void:
	_chosen = group
	_speed = 0.0
	_set_scroll(_groups[group].y if group >= 0 else 0.0)


# --- The finger on the list

func _press_rows(place: Vector2) -> void:
	_was_thrown = _speed != 0.0
	_speed = 0.0
	_is_scrolling = false
	_pressed_y = place.y
	_pressed_scroll = _scroll
	_last_scroll = _scroll
	_held_row = NO_ROW if _was_thrown else _find_row(place)
	_paper.queue_redraw()


func _slide_rows(place: Vector2) -> void:
	if not _is_scrolling and absf(place.y - _pressed_y) >= SCROLL_SLIP and _total > _get_view_height():
		_is_scrolling = true
		_pressed_y = place.y  # no jump
		_held_row = NO_ROW
		_chosen = -1
	if _is_scrolling:
		_set_scroll(_pressed_scroll + _pressed_y - place.y)


func _tap_row() -> void:
	if _held_row != NO_ROW and not _is_deaf:
		_show_detail(_groups[_held_row.x].rows[_held_row.y].feat)


func _leave_rows(_is_canceled: bool) -> void:
	_held_row = NO_ROW
	_is_scrolling = false
	_paper.queue_redraw()


func _process(delta: float) -> void:
	if _is_scrolling:
		_speed = lerpf(_speed, (_scroll - _last_scroll) / delta, SPEED_SHARE)
		_last_scroll = _scroll
	elif _speed != 0.0:
		var before := _scroll
		_set_scroll(_scroll + _speed * delta)
		_speed *= exp(-SLOWING * delta)
		if absf(_speed) < SLOWEST or _scroll == before:
			_speed = 0.0


# --- The finger on the rail

func _press_rail(place: Vector2) -> void:
	_pressed_scroll = _scroll
	_slide_rail(place)


func _slide_rail(place: Vector2) -> void:
	var share := inverse_lerp(Style.RAIL_TOP, height - Style.RAIL_BOTTOM, place.y)
	_go_to_group(clampi(roundi(share * (_groups.size() - 1)), 0, _groups.size() - 1))


## The choice is made, unless the phone took the finger away.
func _leave_rail(is_canceled: bool) -> void:
	if is_canceled:
		_chosen = -1
		_set_scroll(_pressed_scroll)
	_paper.queue_redraw()


# --- The drawing

func _draw_content() -> void:
	if _detail:
		_draw_detail()
	else:
		_draw_list()


func _draw_list() -> void:
	var width := _paper.size.x
	var bottom := _paper.size.y - BUTTONS_HEIGHT - Style.LIST_END_GAP
	var right := _get_rows_width()
	var group := _get_group()
	for i in range(group, _groups.size()):
		var y: float = Style.LIST_TOP + _groups[i].y - _scroll
		if y > bottom:
			break
		_draw_rows(i, y + _head_height, bottom)
		_draw_head(i, y)
	if _scroll > 0.0:
		var next: float = _groups[group + 1].y - _scroll - _head_height if group + 1 < _groups.size() else 0.0
		_draw_head(group, Style.LIST_TOP + minf(next, 0.0))
	_paper.draw_rect(Rect2(0.0, 0.0, width, Style.LIST_TOP), Style.PAPER)
	_paper.draw_rect(Rect2(0.0, bottom, width, _paper.size.y - bottom), Style.PAPER)
	if _total > _get_view_height():
		_paper.draw_rect(Rect2(0.0, bottom, right, Style.LIST_END_LINE_WIDTH), Style.LINE)
	_paper._write(Texts.read("feats_title"), Vector2(SIDE, Style.LIST_TITLE_Y), TITLE_SIZE)
	if _has_rail():
		_draw_rail(_chosen if _chosen >= 0 else group)
		if _rail.is_down:
			_draw_bubble(_chosen, bottom)


func _draw_rows(group: int, top: float, bottom: float) -> void:
	var right := _get_rows_width()
	var line_end := right if _has_rail() else right - SIDE
	var rows: Array = _groups[group].rows
	for i in rows.size():
		var y := top + i * _row_height
		if y + _row_height < Style.LIST_TOP or y > bottom:
			continue
		var middle := y + _row_height / 2.0
		var is_held := _held_row == Vector2i(group, i) and _rows.is_held
		if is_held:
			_paper.draw_rect(Rect2(0.0, y, right, _row_height), Style.HELD)
		elif i > 0:
			_paper.draw_rect(Rect2(Style.ROW_TEXT_X, y, line_end - Style.ROW_TEXT_X, Style.ROW_LINE_WIDTH), Style.LINE)
		FeatIcons.draw(_paper, rows[i].icon, Vector2(Style.ROW_ICON_X, middle), Style.ROW_ICON_RADIUS, Style.PAPER if is_held else Style.MEDAL, Style.HELD if is_held else Style.PAPER)
		_paper._write(rows[i].text, Vector2(Style.ROW_TEXT_X, middle), Style.ROW_TEXT_SIZE)


func _draw_head(group: int, y: float) -> void:
	_paper.draw_rect(Rect2(0.0, y, _get_rows_width(), _head_height), Style.LINE)
	_paper._write(_groups[group].name, Vector2(SIDE, y + _head_height / 2.0), Style.LEVEL_TEXT_SIZE)


func _draw_rail(group: int) -> void:
	var paper_height := _paper.size.y
	_paper.draw_line(Vector2(Style.RAIL_X, Style.RAIL_TOP), Vector2(Style.RAIL_X, paper_height - Style.RAIL_BOTTOM), Style.RAIL, Style.RAIL_WIDTH, true)
	for i in _groups.size():
		_paper.draw_circle(Vector2(Style.RAIL_X, _get_rail_y(i, paper_height)), Style.RAIL_DOT_RADIUS, Style.RAIL_DOT, true, -1.0, true)
	_paper._draw_plate(Rect2(Vector2(Style.RAIL_X, _get_rail_y(group, paper_height)) - Style.CURSOR_SIZE / 2.0, Style.CURSOR_SIZE), Style.HELD, Style.CURSOR_CORNER, Style.INK)


## The level under the finger and its neighbours, where the finger hides nothing.
func _draw_bubble(group: int, bottom: float) -> void:
	var half := Style.BUBBLE_SIZE.y / 2.0 + Style.BUBBLE_MARGIN
	var y := clampf(_get_rail_y(group, _paper.size.y) - Style.BUBBLE_UP, half, maxf(bottom - half, half))
	var plate := Rect2(Vector2(Style.RAIL_X - Style.BUBBLE_TO_RAIL - Style.BUBBLE_SIZE.x, y - Style.BUBBLE_SIZE.y / 2.0), Style.BUBBLE_SIZE)
	_paper._draw_plate(plate, Style.INK, Style.BUBBLE_CORNER, Style.PAPER)
	for step in [-1, 0, 1]:
		var i: int = group + step
		if i >= 0 and i < _groups.size():
			_paper._write(_groups[i].name, Vector2(plate.get_center().x, y + step * Style.BUBBLE_STEP), Style.BUBBLE_NEAR_TEXT_SIZE if step else Style.BUBBLE_TEXT_SIZE, Style.BUBBLE_NEAR_TEXT if step else Style.BUBBLE_TEXT, HORIZONTAL_ALIGNMENT_CENTER)


func _get_facts_y() -> float:
	return Style.DETAIL_FACTS_Y if _detail.lines.size() == 1 else Style.DETAIL_FACTS_Y_LONG


## What is not known is not written.
func _draw_detail() -> void:
	var right := _paper.size.x - SIDE
	FeatIcons.draw(_paper, _detail.icon, Style.DETAIL_ICON_AT, Style.DETAIL_ICON_RADIUS)
	for i: int in _detail.lines.size():
		_paper._write(_detail.lines[i], Vector2(Style.DETAIL_TEXT_X, Style.DETAIL_ICON_AT.y + (i - (_detail.lines.size() - 1) / 2.0) * Style.DETAIL_TEXT_STEP), Style.DETAIL_TEXT_SIZE)
	var y := _get_facts_y()
	if _detail.level or _detail.day:
		var middle := _begin_fact(y, Style.DETAIL_PLACE_HEIGHT)
		_paper._write(_detail.level, Vector2(SIDE, middle), Style.DETAIL_FACT_SIZE)
		_paper._write(_detail.day, Vector2(right, middle), Style.DETAIL_FACT_SIZE, Style.INK, HORIZONTAL_ALIGNMENT_RIGHT)
		y += Style.DETAIL_PLACE_HEIGHT
	if _detail.best:
		var middle := _begin_fact(y, Style.DETAIL_BEST_HEIGHT)
		_paper._write(Texts.read("detail_best"), Vector2(SIDE, middle), Style.DETAIL_FACT_SIZE)
		_paper._write(_detail.best, Vector2(right, middle), Style.DETAIL_BEST_SIZE, Style.INK, HORIZONTAL_ALIGNMENT_RIGHT)
		y += Style.DETAIL_BEST_HEIGHT
	if _detail.ball:
		_paper._write(Texts.read("detail_ball"), Vector2(SIDE, _begin_fact(y, Style.DETAIL_BALL_HEIGHT)), Style.DETAIL_FACT_SIZE)


## Its thin line. Gives the middle of what is under it.
func _begin_fact(y: float, fact_height: float) -> float:
	_paper.draw_rect(Rect2(SIDE, y, _paper.size.x - 2.0 * SIDE, Style.DETAIL_LINE_WIDTH), Style.LINE)
	return y + fact_height / 2.0
