# A sheet of paper that comes up from the bottom of the screen, with « Retour » and one main button. Each sheet of the menu writes its own content on it.
# _open_full: from the top to the bottom of the screen, for the sheets of the places of the island. _open: only as high as its content.
# One answer for each opening: after « Retour » or the main button, a sheet is deaf until it is shown again.
class_name Sheet
extends CanvasLayer

const RISE_S := 0.4  # with the camera that comes closer
const FALL_S := 0.2
const SIDE := 20.0
const TITLE_SIZE := 28
const TITLE_Y := 35.0
const TEXT_SIZE := 17
const SMALL_SIZE := 16
const BUTTONS_HEIGHT := 101.0  # from the top of the buttons to the bottom of the screen
const BUTTONS_GAP := 34.0
const SHORT_SCREEN := 760.0  # below, the picture above the sheet needs the room
const PICTURES_AHEAD := 2  # one to lay out, one that is drawn for sure
const LARGEST_COVERED := 0.8  # of the screen: the camera keeps the place in the rest, even under a full sheet

signal back_pressed

## Of the paper once it is up.
var height := 0.0
## What the camera takes as covered once it is up, on the right side of a screen that lies, or at the bottom: the camera shows its place in the rest.
var covered: Vector2:
	get:
		return Vector2(GameScreen.WIDTH, 0.0) if GameScreen.is_lying() else Vector2(0.0, minf(height, LARGEST_COVERED * _get_screen_height()))

## How many times the back gesture of the phone has something to close: 1, or 2 when the sheet shows the detail of one of its lines.
var depth := 1

var _is_deaf := true
var _is_full := false
var _move: Tween

@onready var _paper: TouchZone = $Papier
@onready var _back: TouchButton = $Papier/Retour
@onready var _main: TouchButton = $Papier/Principal


func _ready() -> void:
	hide()
	_back.caption = Texts.read("back")
	_paper.draw.connect(_draw_paper)
	_back.tapped.connect(go_back)
	get_window().size_changed.connect(_lay_out)
	_lay_out()


## The paper goes back down.
func close() -> void:
	_is_deaf = true
	if visible:
		_start_move(0.0, FALL_S, Tween.EASE_IN)
		_move.tween_callback(hide)


## Behind the loading screen, once the sheet has been given what it shows: what is drawn for the first time stops the picture, so it is drawn there. Then put_away().
func draw_ahead() -> void:
	_move.kill()
	_place(height)
	for i in PICTURES_AHEAD:
		await get_tree().process_frame


## At once, without the way down.
func put_away() -> void:
	_is_deaf = true
	if _move:
		_move.kill()
	hide()


## « Retour », or the back gesture of the phone: closes one level, here the sheet. A sheet with a detail goes back to its list first.
func go_back() -> void:
	_answer(back_pressed)


func _open(content_height: float, gap := BUTTONS_GAP) -> void:
	height = content_height + gap + BUTTONS_HEIGHT
	if not visible:
		_place(0.0)
	show()
	_is_deaf = false
	_paper.queue_redraw()
	_start_move(height, RISE_S, Tween.EASE_OUT)


## From the top to the bottom of the screen, and still so when the screen changes.
func _open_full() -> void:
	_is_full = true
	_open(_get_screen_height() - BUTTONS_HEIGHT, 0.0)


func _get_screen_height() -> float:
	return get_viewport().get_visible_rect().size.y


func _start_move(top: float, duration_s: float, easing: Tween.EaseType) -> void:
	if _move:
		_move.kill()
	_move = create_tween()
	_move.tween_method(_place, -_paper.offset_top, top, duration_s).set_trans(Tween.TRANS_CUBIC).set_ease(easing)


## How much of the paper is in the screen. Its size never changes on the way: what is on it does not move.
func _place(shown: float) -> void:
	_paper.offset_top = -shown
	_paper.offset_bottom = height - shown


## The sheet stays as wide as on a phone. The phone may be folded or turned, or its browser hide its bars, while a full one is open.
func _lay_out() -> void:
	GameScreen.lay_bar(_paper, 0.0)
	if _is_full and visible and not _is_deaf:
		height = _get_screen_height()
		_move.kill()
		_place(height)
		_arrange()
		_paper.queue_redraw()


## The places of what is on a full sheet, for its present height.
func _arrange() -> void:
	pass


func _is_screen_short() -> bool:
	return _get_screen_height() < SHORT_SCREEN


func _answer(told: Signal) -> void:
	if not _is_deaf:
		_is_deaf = true
		told.emit()


func _draw_paper() -> void:
	_paper.draw_rect(Rect2(Vector2.ZERO, _paper.size), TouchZone.CREAM)
	_draw_content()
	_paper.draw_rect(Rect2(0.0, 0.0, _paper.size.x, 2.0), TouchZone.NIGHT)
	if _paper.position.x > 0.0:  # the picture goes on beside it
		_paper.draw_rect(Rect2(0.0, 0.0, 2.0, _paper.size.y), TouchZone.NIGHT)
		_paper.draw_rect(Rect2(_paper.size.x - 2.0, 0.0, 2.0, _paper.size.y), TouchZone.NIGHT)


## On _paper, with its _write.
func _draw_content() -> void:
	pass
