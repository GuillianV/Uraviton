# The end of a game: the time, what it is worth next to the record, and « Recommencer ». Low, so that the finish stays in view. A new feat has its card at the top.
extends Sheet

const NOTE_SIZE := 19
const TIME_HEIGHT := 60.0
const BUTTON_WAIT_S := 0.6  # the thumb that was still driving touches nothing by mistake

## The card hides the flag: it comes when the feast is over, and « Recommencer » does not wait for it.
const FEAST := preload("res://art/arrivee.gd")

signal restart_pressed

var _note: Array[String] = []

@onready var _card: FeatCard = $HautFait


func _ready() -> void:
	super()
	_main.text = Texts.read("restart")
	_main.tapped.connect(_answer.bind(restart_pressed))


## record_s: the best time BEFORE this game, 0 when there was none. feat: the one to show, "" for none.
func show_result(time_s: float, record_s := 0.0, feat := "") -> void:
	time_s = snappedf(time_s, 0.01)  # as the memory keeps it: the same time here and in the records
	_note = compare(time_s, record_s)
	$Papier/Temps.show_time(time_s)
	# On a short screen, a lower sheet: the ball is just above it.
	$Papier/Temps.position.y = 14.0 if _is_screen_short() else 26.0
	_open(78.0 if _is_screen_short() else 101.0, 22.0 if _is_screen_short() else BUTTONS_GAP)
	_is_deaf = true
	_move.tween_interval(BUTTON_WAIT_S - RISE_S)
	_move.tween_callback(func() -> void: _is_deaf = false)
	_card.set_feat(feat)
	if feat:
		_move.tween_interval(FEAST.DURATION_S - BUTTON_WAIT_S)
		_card.slide(_move)


## At once: the next game starts under it.
func close() -> void:
	_is_deaf = true
	if _move:
		_move.kill()
	hide()


func _lay_out() -> void:
	super()
	GameScreen.lay_bar(_card, Style.CARD_MARGIN)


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
		_paper._write(_note[i], Vector2(_paper.size.x - SIDE, $Papier/Temps.position.y + TIME_HEIGHT / 2.0 + (i - (_note.size() - 1) / 2.0) * 24.0), NOTE_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
