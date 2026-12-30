# The screen shown while a level or the island is built. Nothing on it moves: it stays right when the game freezes for seconds.
# To be put after everything else in the root of the tree: it must outlive the scene that is replaced, and take the finger before it.
extends CanvasLayer

const FADE_S := 0.25
const FRAMES_TO_SHOW := 3  # asked, drawn, then really on the glass
const STANDING := "res://art/chargement/ile.webp"
const LYING := "res://art/chargement/ile_large.webp"
const BALLS := {
	"rouge": preload("res://art/chargement/rouge.webp"),
	"jaune": preload("res://art/chargement/jaune.webp"),
	"bleue": preload("res://art/chargement/bleue.webp"),
	"pasteque": preload("res://art/chargement/pasteque.webp"),
	"ballon": preload("res://art/chargement/ballon.webp"),
	"agate": preload("res://art/chargement/agate.webp"),
	"galet": preload("res://art/chargement/galet.webp"),
}
const STANDING_BALL := Rect2(0.12040, 0.44638, 0.45039, 0.19517)  # of the island picture: written by espace/artiste/affiche.py
const LYING_BALL := Rect2(0.19908, 0.45584, 0.15408, 0.27446)
const TOP_SHARE := 0.35  # of what a short screen cuts, how much is sky
const LYING_LEFT_SHARE := 0.2  # of what a narrow lying screen cuts, how much is on the side of the ball
const LYING_TITLE := Vector2(0.71, 0.13)  # middle of the title, in shares of the screen: the free sky
const TITLE_Y := 78.0
const TITLE_SIZE := 46
const OUTLINE := 10

## The screen is on the glass: the long work can start.
signal shown

## Kept from one loading to the next, so that « Jouer » and « Retour » answer at once. Only the one in use: the wide one takes 15 MB.
static var _island: Texture2D

var _title := ""
var _ball: Texture2D
var _is_lying := false
var _fingers: Array[int] = []
var _turn := 0  # one more at each open and close: what waited for the turn before stops

@onready var _picture: TouchZone = $Image


func _ready() -> void:
	hide()
	set_process_input(false)
	_picture.set_process_input(false)  # it only draws: the fingers are taken here
	_picture.draw.connect(_draw_picture)
	_choose_island()  # read before the first "Jouer", which must answer at once


## ball_id: the ball of the player, in front.
func open(title: String, ball_id := "rouge") -> void:
	_turn += 1
	var turn := _turn
	_title = title
	_ball = BALLS[ball_id if ball_id in BALLS else "rouge"]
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


func _choose_island() -> void:
	_is_lying = GameScreen.is_lying()
	var path := LYING if _is_lying else STANDING
	if not _island or _island.resource_path != path:
		_island = load(path)


func _draw_picture() -> void:
	_choose_island()  # the phone may have turned
	var screen := _picture.size
	var whole := _island.get_size()
	whole *= maxf(screen.x / whole.x, screen.y / whole.y)
	var ball_part := LYING_BALL if _is_lying else STANDING_BALL
	var place := Rect2((screen - whole) * Vector2(LYING_LEFT_SHARE if _is_lying else 0.5, TOP_SHARE), whole)
	_picture.draw_texture_rect(_island, place, false)
	_picture.draw_texture_rect(_ball, Rect2(place.position + ball_part.position * whole, ball_part.size * whole), false)
	var title_at := screen * LYING_TITLE if _is_lying else Vector2(screen.x / 2.0, TITLE_Y)
	_write_outlined(Texts.read("loading"), title_at, TITLE_SIZE, OUTLINE)


func _write_outlined(text: String, middle: Vector2, text_size: int, outline: int) -> void:
	var font := TouchZone.FONT
	var at := middle + Vector2(-_picture._measure(text, text_size) / 2.0, (font.get_ascent(text_size) - font.get_descent(text_size)) / 2.0)
	_picture.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, outline, TouchZone.NIGHT)
	_picture.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, TouchZone.CREAM)
