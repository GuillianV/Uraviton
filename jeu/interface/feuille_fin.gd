# The end of a game: the time, what it is worth next to the record, and « Recommencer ». Low, so that the finish stays in view. Each new feat has its card at the top.
extends Sheet

const NOTE_SIZE := 19
const SHORT_SCREEN := 760.0  # below, the picture above the sheet needs the room
const BUTTON_WAIT_S := 0.6  # the thumb that was still driving touches nothing by mistake

## The cards hide the flag: they come when the feast is over, and « Recommencer » does not wait for them.
const FEAST := preload("res://art/arrivee.gd")
const CARDS_S := 0.3  # their way down

## What is drawn for the first time makes the picture longer: one thing at a time, before it enters the screen.
const BUTTON_STEP_S := 0.04
const CARD_STEP_S := 0.1

signal restart_pressed

var _note: Array[String] = []
var _drawing: Tween  # the buttons, one by one

var _cards_bottom := 0.0  # of the lowest one, once they are down
var _cards_shown := 0.0  # 0: above the screen, 1: down

@onready var _cards: Control = $HautsFaits


func _ready() -> void:
	super()
	_main.text = Texts.read("restart")
	_main.tapped.connect(_answer.bind(restart_pressed))


## record_s: the best time BEFORE this game, 0 when there was none. feats: the new ones, a card for each, from the top.
func show_result(time_s: float, record_s := 0.0, feats: Array[String] = []) -> void:
	time_s = snappedf(time_s, 0.01)  # as the memory keeps it: the same time here and in the records
	_note = compare(time_s, record_s)
	$Papier/Temps.show_time(time_s)
	# On a short screen, a lower sheet: the ball is just above it.
	var is_short := _get_screen_height() < SHORT_SCREEN
	$Papier/Temps.position.y = 14.0 if is_short else 26.0
	_open(78.0 if is_short else 101.0, 22.0 if is_short else BUTTONS_GAP)
	_is_deaf = true
	_drawing = create_tween()
	for button: TouchButton in [_back, _main]:
		button.hide()
		_drawing.tween_interval(BUTTON_STEP_S)
		_drawing.tween_callback(button.show)
	_move.tween_interval(BUTTON_WAIT_S - RISE_S)
	_move.tween_callback(func() -> void: _is_deaf = false)
	_set_cards(feats)
	if feats:
		for card: FeatCard in _cards.get_children():
			card.hide()
			_move.tween_interval(CARD_STEP_S)
			_move.tween_callback(card.show)
		_move.tween_interval(FEAST.DURATION_S - BUTTON_WAIT_S - feats.size() * CARD_STEP_S)
		_move.tween_method(_slide_cards, 0.0, 1.0, CARDS_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## At once: the next game starts under it.
func close() -> void:
	put_away()
	if _drawing:
		_drawing.kill()
	_set_cards([])


## Behind the loading screen: all it can write, the cards in both sizes, one record beaten and one not.
func prepare() -> void:
	var all: Array[String] = []
	all.assign(Feats.ALL.keys())
	var shown := [[all, 83.4, 95.6], [all.slice(0, Style.CARD_NORMAL_MOST), 95.6, 83.4], [all.slice(-Style.CARD_NORMAL_MOST), 47.0, 82.9]]
	for one: Array in shown:
		show_result(one[1], one[2], one[0])
		_drawing.kill()
		for node: Control in [_back, _main] + _cards.get_children():
			node.show()
		_slide_cards(1.0)
		await draw_ahead()
	close()


func _lay_out() -> void:
	super()
	_lay_cards()


## Above the screen.
func _set_cards(feats: Array[String]) -> void:
	for card in _cards.get_children():
		card.free()
	for feat in feats:
		_cards.add_child(FeatCard.new(feat))
	_cards_shown = 0.0
	_lay_cards()


func _lay_cards() -> void:
	var rows := Style.CARD_ROWS_LYING if GameScreen.is_lying() else _cards.get_child_count()
	var is_small := not GameScreen.is_lying() and _cards.get_child_count() > Style.CARD_NORMAL_MOST
	var look := Style.CARD_SMALL if is_small else Style.CARD_NORMAL
	_cards_bottom = 0.0
	for card: FeatCard in _cards.get_children():
		GameScreen.lay_bar(card, Style.CARD_MARGIN)
		var to_left := card.get_index() / rows * (card.offset_right - card.offset_left + Style.CARD_COLUMN_GAP)
		card.offset_left -= to_left
		card.offset_right -= to_left
		card.offset_top = Style.CARD_TOP + card.get_index() % rows * (look.height + look.gap)
		card.offset_bottom = card.offset_top + look.height
		card.set_look(look)
		_cards_bottom = maxf(_cards_bottom, card.offset_bottom)
	_slide_cards(_cards_shown)


## All together, as one block.
func _slide_cards(shown: float) -> void:
	_cards_shown = shown
	_cards.position.y = (shown - 1.0) * _cards_bottom


## What is written beside the time: nothing the first time. Only what is true, counted on the tenths that the player sees.
static func compare(time_s: float, record_s: float) -> Array[String]:
	if record_s <= 0.0:
		return []
	if snappedf(time_s, 0.01) >= snappedf(record_s, 0.01):  # hundredths are what the memory keeps
		return [Texts.read("finish_record"), TimeDigits.write(record_s)]
	var tenths := TimeDigits.count_tenths(record_s) - TimeDigits.count_tenths(time_s)
	var lines: Array[String] = [Texts.read("finish_new_record")]
	if tenths:
		lines.append(Texts.read("finish_better_by").format({"seconds": "%d,%d" % [tenths / 10, tenths % 10]}))
	return lines


func _draw_content() -> void:
	for i in _note.size():
		_paper._write(_note[i], Vector2(_paper.size.x - SIDE, $Papier/Temps.get_rect().get_center().y + (i - (_note.size() - 1) / 2.0) * 24.0), NOTE_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
