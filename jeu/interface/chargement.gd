# The screen shown while a level or the island is built. Nothing on it moves: it stays right when the game freezes for seconds.
# To be put after everything else in the root of the tree: it must outlive the scene that is replaced, and take the finger before it.
extends CanvasLayer

const FADE_S := 0.25
const FRAMES_TO_SHOW := 3  # asked, drawn, then really on the glass
const ISLAND := preload("res://art/chargement/ile.webp")
const BALL_PART := Rect2(0.12040, 0.44638, 0.45039, 0.19517)  # of the island picture: written by espace/artiste/affiche.py
const TOP_SHARE := 0.35  # of what a short screen cuts, how much is sky
const LYING_BALL_Y := 0.54  # of a screen that lies, where the middle of the ball is: the picture is drawn for an upright one
const TITLE_Y := 78.0
const TITLE_SIZE := 46
const NOTE_Y := 121.0
const NOTE_SIZE := 20
const OUTLINE := 10

## The screen is on the glass: the long work can start.
signal shown

var _title := ""
var _ball: Texture2D
var _fingers: Array[int] = []
var _turn := 0  # one more at each open and close: what waited for the turn before stops

@onready var _picture: TouchZone = $Image


func _ready() -> void:
	hide()
	set_process_input(false)
	_picture.set_process_input(false)  # it only draws: the fingers are taken here
	_picture.draw.connect(_draw_picture)


## ball_id: the ball of the player, in front.
func open(title: String, ball_id := "rouge") -> void:
	_turn += 1
	var turn := _turn
	_title = title
	_ball = load("res://art/chargement/%s.webp" % (ball_id if ball_id in Balls.NAMES else "rouge"))
	_fingers.clear()
	_picture.modulate.a = 1.0
	_picture.queue_redraw()
	show()
	set_process_input(true)
	for i in FRAMES_TO_SHOW:
		await get_tree().process_frame  # not frame_post_draw: it never comes in a test without a screen
	if turn == _turn:
		shown.emit()


## The finger plays at once; the picture is gone in 0.3 s.
func close() -> void:
	if not visible:
		return
	_turn += 1
	var turn := _turn
	set_process_input(false)
	for i in 2:  # the frame after a freeze counts all of it: the fade would be over before it is seen
		await get_tree().process_frame
	if turn != _turn:
		return
	var fade := create_tween()
	fade.tween_property(_picture, "modulate:a", 0.0, FADE_S)
	await fade.finished
	if turn == _turn:
		hide()


## A finger that was already down keeps its release: the button under it must not stay held.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_fingers.append(event.index)
	elif not (event is InputEventScreenTouch or event is InputEventScreenDrag) or event.index not in _fingers:
		return
	if event is InputEventScreenTouch and not event.pressed:
		_fingers.erase(event.index)
	get_viewport().set_input_as_handled()


func _draw_picture() -> void:
	var screen := _picture.size
	var whole := ISLAND.get_size()
	whole *= maxf(screen.x / whole.x, screen.y / whole.y)
	var place := Rect2(Vector2((screen.x - whole.x) / 2.0, (screen.y - whole.y) * TOP_SHARE), whole)
	var middle_x := screen.x / 2.0
	if GameScreen.is_lying():  # the whole ball on the left, the title on its right
		place.position.y = clampf(screen.y * LYING_BALL_Y - BALL_PART.get_center().y * whole.y, screen.y - whole.y, 0.0)
		middle_x = (place.position.x + BALL_PART.end.x * whole.x + screen.x) / 2.0
	_picture.draw_texture_rect(ISLAND, place, false)
	_picture.draw_texture_rect(_ball, Rect2(place.position + BALL_PART.position * whole, BALL_PART.size * whole), false)
	_write_outlined(_title, middle_x, TITLE_Y, TITLE_SIZE, OUTLINE)
	_write_outlined("Un instant…", middle_x, NOTE_Y, NOTE_SIZE, roundi(OUTLINE * 0.6))


func _write_outlined(text: String, middle_x: float, y: float, text_size: int, outline: int) -> void:
	var font := TouchZone.FONT
	var at := Vector2(middle_x - _picture._measure(text, text_size) / 2.0, y + (font.get_ascent(text_size) - font.get_descent(text_size)) / 2.0)
	_picture.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, outline, TouchZone.NIGHT)
	_picture.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, TouchZone.CREAM)
