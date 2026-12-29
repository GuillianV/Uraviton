# The end of a game: the time, what it is worth next to the record, and what to do now. Low, so that the finish stays in view.
# With one level, the main button starts again. With a next level, it goes there, and « Recommencer » is a round button.
extends Sheet

const NOTE_SIZE := 19
const TIME_HEIGHT := 60.0
const BUTTON_WAIT_S := 0.6  # the thumb that was still driving touches nothing by mistake

signal restart_pressed
signal next_pressed

var _note: Array[String] = []

@onready var _again: TouchButton = $Papier/Encore


func _ready() -> void:
	super()
	_again.tapped.connect(_answer.bind(restart_pressed))
	_main.tapped.connect(func() -> void: _answer(next_pressed if _again.visible else restart_pressed))


## record_s: the best time BEFORE this game, 0 when there was none.
func show_result(time_s: float, record_s := 0.0, has_next := false) -> void:
	time_s = snappedf(time_s, 0.01)  # as the memory keeps it: the same time here and in the records
	_note = compare(time_s, record_s)
	$Papier/Temps.show_time(time_s)
	_again.visible = has_next
	_main.text = "Niveau suivant" if has_next else "Recommencer"
	_main.text_size = 20 if has_next else 22
	_main.drawing = TouchButton.Drawing.NONE if has_next else TouchButton.Drawing.RESTART
	_main.offset_left = 200.0 if has_next else 106.0
	# On a short screen, a lower sheet: the ball is just above it.
	$Papier/Temps.position.y = 14.0 if _is_screen_short() else 26.0
	_open(78.0 if _is_screen_short() else 101.0, 22.0 if _is_screen_short() else BUTTONS_GAP)
	_is_deaf = true
	_move.tween_interval(BUTTON_WAIT_S - RISE_S)
	_move.tween_callback(func() -> void: _is_deaf = false)


## At once: the next game starts under it.
func close() -> void:
	_is_deaf = true
	if _move:
		_move.kill()
	hide()


## What is written beside the time. Only what is true, counted on the tenths that the player sees.
static func compare(time_s: float, record_s: float) -> Array[String]:
	if record_s <= 0.0:
		return ["Ton premier temps"]
	if snappedf(time_s, 0.01) >= snappedf(record_s, 0.01):  # hundredths are what the memory keeps
		return ["Ton record", TimeDigits.write(record_s)]
	var tenths := TimeDigits.count_tenths(record_s) - TimeDigits.count_tenths(time_s)
	return ["Nouveau record", "%d,%d s de mieux" % [tenths / 10, tenths % 10] if tenths else "de justesse"]


func _draw_content() -> void:
	for i in _note.size():
		_paper._write(_note[i], Vector2(_paper.size.x - SIDE, $Papier/Temps.position.y + TIME_HEIGHT / 2.0 + (i - (_note.size() - 1) / 2.0) * 24.0), NOTE_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
