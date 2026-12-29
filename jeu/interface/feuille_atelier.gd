# The sheet of the workshop: the balls that the player has, and nothing about the others. Touching one shows it, the main button takes it.
extends Sheet

const COLUMN_COUNT := 4
const CELL := 72.0
const ROW_STEP := 92.0
const BALL_SIZE := 68.0
const NOTE_Y := 68.0
const BALLS_TOP := 98.0
const BALLS_TOP_ALONE := 71.0
const TURN := Vector3(0.5, 0.6, 0.2)  # the side of the balls that shows their drawing best

## A ball was touched, not taken yet: the one to put on the stand.
signal ball_shown(id: String)
signal ball_chosen(id: String)

var _balls: Array[String] = []
var _current := ""
var _shown := ""

@onready var _picture: TextureRect = $Papier/Boules
@onready var _view: SubViewport = $Vue


func _ready() -> void:
	super()
	_picture.texture = _view.get_texture()
	_main.text = BallWord.fill("Choisir {ce} {mot}")
	_main.tapped.connect(_choose)


## balls: GameMemory.balls. current: the one the player rolls with.
func show_balls(balls: Array[String], current: String) -> void:
	_balls.assign(Balls.NAMES.keys().filter(func(id: String) -> bool: return id in balls))
	_current = current
	for tile in _picture.get_children():
		tile.queue_free()
	var content := Vector2(_paper.size.x - 2.0 * SIDE, ceilf(_balls.size() / float(COLUMN_COUNT)) * ROW_STEP - ROW_STEP + CELL)
	_picture.position = Vector2(SIDE, BALLS_TOP if _has_note() else BALLS_TOP_ALONE)
	_picture.size = content
	for i in _balls.size():
		var tile := BallTile.new()
		tile.id = _balls[i]
		tile.size = Vector2(CELL, CELL)
		tile.position = Vector2(i % COLUMN_COUNT * (content.x - CELL) / (COLUMN_COUNT - 1), floorf(i / float(COLUMN_COUNT)) * ROW_STEP)
		tile.tapped.connect(_show_ball.bind(tile.id))
		_picture.add_child(tile)
	_take_picture(content)
	_mark(current)
	_open(_picture.position.y + content.y)


func _show_ball(id: String) -> void:
	if not _is_deaf and id != _shown:
		_mark(id)
		ball_shown.emit(id)


## The sheet stays open: the player sees that it is done, and goes back when they want.
func _choose() -> void:
	if not _is_deaf and _shown != _current:
		_current = _shown
		_mark(_shown)
		ball_chosen.emit(_shown)


func _mark(id: String) -> void:
	_shown = id
	for tile in _picture.get_children():
		tile.is_shown = tile.id == id
		tile.queue_redraw()
	_main.visible = id != _current
	_paper.queue_redraw()


## With one ball, this note would tell that there are others.
func _has_note() -> bool:
	return _balls.size() > 1


func _draw_content() -> void:
	_paper._write(BallWord.fill(Balls.NAMES.get(_shown, "")), Vector2(SIDE, TITLE_Y), TITLE_SIZE)
	if _has_note():
		_paper._write(BallWord.fill("Seul le look change : tes {mots} roulent pareil."), Vector2(SIDE, NOTE_Y), TEXT_SIZE)
	if not _main.visible:
		_paper._write(BallWord.fill("C’est {ton} {mot} !"), Vector2(_main.position.x + _main.size.x / 2.0, _main.position.y + _main.size.y / 2.0), 22, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)


## The real materials, in one picture taken once: nothing more to draw afterwards.
func _take_picture(content: Vector2) -> void:
	for ball in $Vue/Rangees.get_children():
		ball.queue_free()
	_view.size = content * get_viewport().get_final_transform().get_scale().x
	for i in _balls.size():
		var middle: Vector2 = _picture.get_child(_picture.get_child_count() - _balls.size() + i).get_rect().get_center() - content / 2.0
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.material_override = Balls.get_look(_balls[i])
		ball.position = Vector3(middle.x, -middle.y, 0.0) / content.y  # the camera sees 1 m of height
		ball.rotation = TURN
		ball.scale = Vector3.ONE * BALL_SIZE / content.y
		$Vue/Rangees.add_child(ball)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


class BallTile:
	extends TouchZone

	var id := ""
	var is_shown := false

	func _draw() -> void:
		if is_shown or is_held:
			draw_circle(size / 2.0, size.x / 2.0 + 4.5, NIGHT if is_shown else YELLOW, false, 3.0, true)
