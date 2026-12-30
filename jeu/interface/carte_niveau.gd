# The card of a level, at the bottom of the island: its name, the three best times of the player, « Jouer ». It has no « Retour »: the finger still pushes the ball everywhere around it.
# With Accounts.are_shown, a taller one: three tabs, the player, the friends, the world. It looks for nothing: show_level, then show_list for each list, as soon as it is known.
# « Jouer » is at the same place on both.
class_name LevelCard
extends Sheet

enum Tab { YOU, FRIENDS, WORLD }
enum State { GUEST, LOADING, LIST, NO_FRIEND, NO_NETWORK, NO_ANSWER }

const CARD_HEIGHT := 104.0
const BOTTOM_GAP := 14.0
const SIDE_GAP := 12.0
const RADIUS := 26.0
const LEFT := 18.0
const NAME_Y := 33.0
const NAME_SIZE := 26
const TIMES_Y := 72.0
const RANK_GAP := 4.0  # from a rank to its time
const TIME_GAP := 7.0  # from a time to the next rank
const TIME_SIZE := 17
const RANK_RADIUS := 10.0
const RANK_SIZE := 13

const TALL_HEIGHT := 240.0
const TALL_NAME_Y := 188.0
const TABS_AT := Vector2(12.0, 5.0)
const TAB_SIZE := Vector2(114.0, 48.0)
const TAB_PRESSED := Rect2(6.0, 10.0, 102.0, 28.0)
const TAB_LINE_Y := 39.0
const TAB_MARK_Y := 36.0  # under the open one
const TAB_MARK_HEIGHT := 4.0
const TAB_MARK_SIDES := 12.0  # wider than its word
const ROWS := 3
const ROWS_TOP := 57.0
const ROW_HEIGHT := 31.0
const ROW_SIDE := 10.0
const RANK_SIDES := 12.0  # around a rank of several digits
const BALL_GAP := 8.0  # on both sides of an Uravi
const BALL_SIZE := 26.0
const NO_BALL_RADIUS := 11.5
const SIDE_BUTTON_SIDE := 16.0  # its paper is 2 inside
const SIDE_BUTTON_TOP := 93.0
const SIDE_BUTTON_HEIGHT := 52.0
const SIDE_BUTTON_SIZE := 20
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"  # of a player's name
const MORE_LETTERS := "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÐÑÒÓÔÕÖØÙÚÛÜÝÞßàáâãäåæçèéêëìíîïðñòóôõöøùúûüýþÿ…"  # too, at the size of the names only

signal play_pressed
## FRIENDS or WORLD: their list is wanted. Also when the tab was already open: that is how to try again.
signal tab_opened(tab: Tab)
signal sign_in_pressed
signal add_friend_pressed

var _level_name := ""
var _times: Array[Dictionary] = []
var _is_tall := false
var _tab := Tab.YOU
var _states := {}  # by tab, of the friends and the world
var _rows := {}
var _tabs: Array[TouchZone] = []
var _balls: Array[UraviPicture] = []
var _side_button := TouchButton.new()


func _ready() -> void:
	super()
	_main.text = Texts.read("play")
	_main.tapped.connect(_answer.bind(play_pressed))
	for tab: Tab in Tab.values():
		_add_tab(tab)
	for i in ROWS:
		_balls.append(UraviPicture.new())
		_paper.add_child(_balls[i])
	_side_button.text_size = SIDE_BUTTON_SIZE
	_side_button.anchor_right = 1.0
	_side_button.offset_left = SIDE_BUTTON_SIDE
	_side_button.offset_right = -SIDE_BUTTON_SIDE
	_side_button.offset_top = SIDE_BUTTON_TOP
	_side_button.offset_bottom = SIDE_BUTTON_TOP + SIDE_BUTTON_HEIGHT
	_side_button.tapped.connect(_on_side_button_tapped)
	_paper.add_child(_side_button)
	_arrange_tall()


## times: what GameMemory.best_times gives, {time_s, day, ball}, the fastest first. No ball for an old one: an empty ring.
## The two other lists are then LOADING, until show_list. For the level that is already open, the tab and the lists stay.
func show_level(level_name: String, times: Array[Dictionary]) -> void:
	var is_same := visible and not _is_deaf and level_name == _level_name
	_level_name = level_name
	_times = times.slice(0, ROWS)
	_is_tall = Accounts.are_shown and (not _times.is_empty() or (is_same and _is_tall))
	if not is_same:
		_tab = Tab.YOU
		_states = {Tab.FRIENDS: State.LOADING, Tab.WORLD: State.LOADING}
		_rows = {Tab.FRIENDS: [], Tab.WORLD: []}
	_paper.set_process_input(not Accounts.are_shown)  # the tall one is large: outside its buttons, the finger goes to the ball
	_open_card()


## After show_level. tab: FRIENDS or WORLD. rows: three at most, {rank, name, ball, time_s, me}, for LIST, and the player alone for NO_FRIEND.
## Without a time of the player the card is the small one, except when friends have some: it opens on them.
func show_list(tab: Tab, state: State, rows: Array = []) -> void:
	_states[tab] = state
	_rows[tab] = rows.slice(0, ROWS)
	if Accounts.are_shown and not _is_tall and tab == Tab.FRIENDS and state == State.LIST and rows and visible and not _is_deaf:
		_is_tall = true
		_tab = Tab.FRIENDS
		_open_card()
	else:
		_arrange_tall()


## As a tap on it does, without the signal.
func show_tab(tab: Tab) -> void:
	_tab = tab
	_arrange_tall()


## Also what the lists will need, whatever they are: every Uravi, every letter of a name.
func draw_ahead() -> void:
	var sample := Control.new()
	sample.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sample.draw.connect(func() -> void:
		for picture: Texture2D in UraviPicture.PICTURES.values():
			sample.draw_texture_rect(picture, Rect2(0.0, 0.0, BALL_SIZE, BALL_SIZE), false)
		for text_size: int in [RANK_SIZE, TIME_SIZE, SIDE_BUTTON_SIZE]:
			sample.draw_string(TouchZone.FONT, Vector2(0.0, BALL_SIZE), LETTERS, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size)
		sample.draw_string(TouchZone.FONT, Vector2(0.0, BALL_SIZE), MORE_LETTERS, HORIZONTAL_ALIGNMENT_LEFT, -1, TIME_SIZE))
	_paper.add_child(sample)
	await super()
	sample.queue_free()


func _add_tab(tab: Tab) -> void:
	var zone := TouchZone.new()
	zone.position = TABS_AT + Vector2(tab * TAB_SIZE.x, 0.0)
	zone.size = TAB_SIZE
	zone.draw.connect(_draw_tab.bind(tab))
	zone.tapped.connect(func() -> void:
		if not _is_deaf:
			show_tab(tab)
			if tab != Tab.YOU:
				tab_opened.emit(tab))
	_tabs.append(zone)
	_paper.add_child(zone)


## « Jouer » does not move when the card grows while it is open.
func _open_card() -> void:
	var content_height := (TALL_HEIGHT if _is_tall else CARD_HEIGHT) + BOTTOM_GAP - BUTTONS_HEIGHT
	var shown := -_paper.offset_top
	if visible and shown > 0.0:
		var hidden := height - shown
		height = content_height + BUTTONS_HEIGHT
		_place(height - hidden)
	_open(content_height, 0.0)
	_arrange_tall()


## The paper stops above the bottom of the screen: what is under it is not the card.
func _place(shown: float) -> void:
	super(shown)
	_paper.offset_bottom -= BOTTOM_GAP


func _lay_out() -> void:
	GameScreen.lay_bar(_paper, SIDE_GAP)


## What the tall card has besides what is drawn on its paper.
func _arrange_tall() -> void:
	for zone in _tabs:
		zone.visible = _is_tall
		zone.queue_redraw()
	var rows := _get_rows() if _is_tall else []
	for i in ROWS:
		_balls[i].visible = i < rows.size() and rows[i].ball
		if _balls[i].visible:
			_balls[i].show_ball(rows[i].ball)
			_balls[i].put(Vector2(_get_ball_x(rows), _get_row_y(i)), BALL_SIZE)
	var state := _get_state()
	_side_button.visible = _is_tall and state in [State.GUEST, State.NO_FRIEND]
	_side_button.text = Texts.read("sign_in") if state == State.GUEST else Texts.read("friend_add")
	_paper.queue_redraw()


func _on_side_button_tapped() -> void:
	if _is_deaf:
		return
	if _get_state() == State.GUEST:  # the card stays: what opens is over it
		sign_in_pressed.emit()
	else:
		add_friend_pressed.emit()


func _get_state() -> State:
	return State.LIST if _tab == Tab.YOU else _states[_tab]


## Of the open tab, all written the same way: {rank, name, ball, time_s, me}.
func _get_rows() -> Array:
	var rows := []
	if _tab == Tab.YOU:
		var today := Time.get_date_string_from_system()
		for i in _times.size():
			rows.append({"rank": i + 1, "name": DayWords.write(_times[i].day, today), "ball": _times[i].get("ball"), "time_s": _times[i].time_s, "me": false})
	elif _get_state() in [State.LIST, State.NO_FRIEND]:
		for row: Dictionary in _rows[_tab]:
			var is_me: bool = row.get("me", false)
			rows.append({"rank": int(row.rank), "name": Texts.read("row_you") if is_me else row.name, "ball": row.get("ball"), "time_s": row.time_s, "me": is_me})
	return rows


## Instead of the names.
func _get_line() -> String:
	match _get_state():
		State.GUEST:
			return Texts.read("guest_friends") if _tab == Tab.FRIENDS else Texts.read("guest_world")
		State.LOADING:
			return Texts.read("loading")
		State.NO_NETWORK:
			return Texts.read("no_network")
		State.NO_ANSWER:
			return Texts.read("no_answer")
	return ""


func _get_row_y(i: int) -> float:
	return ROWS_TOP + (i + 0.5) * ROW_HEIGHT


## The middle of the Uravis: all below each other, after the widest rank.
func _get_ball_x(rows: Array) -> float:
	return LEFT + rows.map(func(row: Dictionary) -> float: return _get_rank_width(row.rank)).max() + BALL_GAP + BALL_SIZE / 2.0


func _get_rank_width(rank: int) -> float:
	return maxf(2.0 * RANK_RADIUS, _paper._measure(_write_rank(rank), RANK_SIZE) + RANK_SIDES)


## 1 203
func _write_rank(rank: int) -> String:
	var written := str(rank)
	for i in range(written.length() - 3, 0, -3):
		written = written.insert(i, " ")
	return written


## The longest names are cut before the time.
func _fit(text: String, room: float) -> String:
	if _paper._measure(text, TIME_SIZE) <= room:
		return text
	while text and _paper._measure(text + "…", TIME_SIZE) > room:
		text = text.left(-1)
	return text + "…"


func _draw_paper() -> void:
	_paper._draw_plate(Rect2(Vector2.ZERO, _paper.size), TouchZone.CREAM, RADIUS, TouchZone.NIGHT)
	if _is_tall:
		_draw_tall()
		return
	_paper._write(_level_name, Vector2(LEFT, NAME_Y if _times else CARD_HEIGHT / 2.0), NAME_SIZE)
	var x := LEFT
	for i in _times.size():
		var written := TimeDigits.write(_times[i].time_s)
		var end := x + 2.0 * RANK_RADIUS + RANK_GAP + _paper._measure(written, TIME_SIZE)
		if end > _main.position.x:  # three times of more than ten minutes: the best ones only
			break
		var middle := Vector2(x + RANK_RADIUS, TIMES_Y)
		_paper.draw_circle(middle, RANK_RADIUS, TouchZone.YELLOW if i == 0 else TouchZone.SAND, true, -1.0, true)
		_paper._write(str(i + 1), middle, RANK_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		_paper._write(written, middle + Vector2(RANK_RADIUS + RANK_GAP, 0.0), TIME_SIZE)
		x = end + TIME_GAP


func _draw_tall() -> void:
	_paper._write(_level_name, Vector2(LEFT, TALL_NAME_Y), NAME_SIZE)
	_paper.draw_rect(Rect2(TABS_AT.x + 6.0, TABS_AT.y + TAB_LINE_Y, Tab.size() * TAB_SIZE.x - 12.0, 1.0), TouchZone.SAND)
	var rows := _get_rows()
	for i in rows.size():
		_draw_row(rows, i)
	_paper._write(_get_line(), Vector2(_paper.size.x / 2.0, _get_row_y(0)), TIME_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_row(rows: Array, i: int) -> void:
	var row: Dictionary = rows[i]
	var y := _get_row_y(i)
	if row.me:
		_paper._draw_plate(Rect2(ROW_SIDE, y - ROW_HEIGHT / 2.0, _paper.size.x - 2.0 * ROW_SIDE, ROW_HEIGHT), Style.LINE, 12.0)
	if i > 0 and row.rank > rows[i - 1].rank + 1:  # people are missing between the two
		_paper.draw_rect(Rect2(LEFT, y - ROW_HEIGHT / 2.0, _paper.size.x - 2.0 * LEFT, 1.0), TouchZone.SAND)
	var width := _get_rank_width(row.rank)
	_paper._draw_plate(Rect2(LEFT, y - RANK_RADIUS, width, 2.0 * RANK_RADIUS), TouchZone.YELLOW if row.rank == 1 else TouchZone.SAND, RANK_RADIUS)
	_paper._write(_write_rank(row.rank), Vector2(LEFT + width / 2.0, y), RANK_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	var ball_x := _get_ball_x(rows)
	if not row.ball:  # an old time: the game did not keep its Uravi
		_paper.draw_circle(Vector2(ball_x, y), NO_BALL_RADIUS, Style.RAIL_DOT, false, 2.0, true)
	var time := TimeDigits.write(row.time_s)
	var name_x := ball_x + BALL_SIZE / 2.0 + BALL_GAP
	var right := _paper.size.x - LEFT
	_paper._write(_fit(row.name, right - _paper._measure(time, TIME_SIZE) - BALL_GAP - name_x), Vector2(name_x, y), TIME_SIZE)
	_paper._write(time, Vector2(right, y), TIME_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_tab(tab: Tab) -> void:
	var zone := _tabs[tab]
	var word: String = [Texts.read("tab_you"), Texts.read("tab_friends"), Texts.read("tab_world")][tab]
	if zone.is_held:
		zone._draw_plate(TAB_PRESSED, TouchZone.YELLOW, TAB_PRESSED.size.y / 2.0)
	zone._write(word, TAB_SIZE / 2.0, TIME_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
	if tab == _tab:
		var width := zone._measure(word, TIME_SIZE) + TAB_MARK_SIDES
		zone._draw_plate(Rect2((TAB_SIZE.x - width) / 2.0, TAB_MARK_Y, width, TAB_MARK_HEIGHT), TouchZone.NIGHT, 2.0)
