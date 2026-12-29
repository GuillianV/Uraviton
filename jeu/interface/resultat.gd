# The end of a game: the time, and one button to start again. At the bottom, under the ball, so that the finish stays in view.
extends CanvasLayer

const RISE_S := 0.22
const BUTTON_WAIT_S := 0.6  # the thumb that was still driving does not start again by mistake

signal restart_pressed

var _rise: Tween

@onready var _sheet: TouchZone = $Feuille
@onready var _button: TouchButton = $Feuille/Recommencer
@onready var _sheet_height := -_sheet.offset_top


func _ready() -> void:
	hide()
	_sheet.draw.connect(_draw_paper)
	_button.tapped.connect(restart_pressed.emit)


func show_result(time_s: float) -> void:
	close()
	$Feuille/Temps.show_time(time_s)
	show()
	_button.hide()
	_place(0.0)
	_rise = create_tween()
	_rise.tween_method(_place, 0.0, 1.0, RISE_S).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rise.tween_interval(BUTTON_WAIT_S - RISE_S)
	_rise.tween_callback(_button.show)


func close() -> void:
	if _rise:
		_rise.kill()
	hide()


## 0: under the screen. 1: in place. A little more is allowed: the paper goes on below the screen.
func _place(share: float) -> void:
	_sheet.offset_top = -_sheet_height * share
	_sheet.offset_bottom = _sheet.offset_top + _sheet_height


func _draw_paper() -> void:
	_sheet.draw_rect(Rect2(0.0, 0.0, _sheet.size.x, _sheet.size.y + 60.0), TouchZone.CREAM)
	_sheet.draw_rect(Rect2(0.0, 0.0, _sheet.size.x, 2.0), TouchZone.NIGHT)
