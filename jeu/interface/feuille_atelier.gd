# The sheet of the workshop: the balls that the player has, near the thumb, and nothing about the others. Touching one shows it large above them, the main button takes it.
extends Sheet

## ball -> its name
const NAMES := {
	"rouge": "ball_red",
	"jaune": "ball_yellow",
	"bleue": "ball_blue",
	"pasteque": "ball_watermelon",
	"ballon": "ball_beach",
	"agate": "ball_agate",
	"galet": "ball_pebble",
}
const COLUMN_COUNT := 4
const CELL := 72.0
const ROW_STEP := 92.0
const BALL_SIZE := 68.0
const PICTURE_TOP := 62.0  # under the name
const LARGE_SIZE := 230.0  # at most: a screen that lies leaves less
const LARGE_GAP := 14.0  # above and under the large ball
const TURN := Vector3(0.5, 0.6, 0.2)  # the side of the balls that shows their drawing best

## A ball was touched, not taken yet: the one to put on the stand.
signal ball_shown(id: String)
signal ball_chosen(id: String)

var _balls: Array[String] = []
var _current := ""
var _shown := ""
var _large := MeshInstance3D.new()

@onready var _picture: TextureRect = $Papier/Boules
@onready var _view: SubViewport = $Vue


func _ready() -> void:
	super()
	_picture.texture = _view.get_texture()
	_large.mesh = SphereMesh.new()
	_large.rotation = TURN
	$Vue.add_child(_large)
	_main.text = Texts.read("ball_choose")
	_main.tapped.connect(_choose)


## balls: GameMemory.balls. current: the one the player rolls with.
func show_balls(balls: Array[String], current: String) -> void:
	_balls.assign(Balls.NAMES.keys().filter(func(id: String) -> bool: return id in balls))
	_current = current
	for tile in _picture.get_children():
		tile.free()
	for id in _balls:
		var tile := BallTile.new()
		tile.id = id
		tile.size = Vector2(CELL, CELL)
		tile.tapped.connect(_show_ball.bind(id))
		_picture.add_child(tile)
	_open_full()
	_arrange()
	_mark(current)


## The rows are just above the buttons, the large ball is in the middle of what is left.
func _arrange() -> void:
	var content := Vector2(_paper.size.x - 2.0 * SIDE, height - BUTTONS_HEIGHT - BUTTONS_GAP - PICTURE_TOP)
	var rows_top := content.y - (ceilf(_balls.size() / float(COLUMN_COUNT)) - 1.0) * ROW_STEP - CELL
	_picture.position = Vector2(SIDE, PICTURE_TOP)
	_picture.size = content
	for i in _balls.size():
		_picture.get_child(i).position = Vector2(i % COLUMN_COUNT * (content.x - CELL) / (COLUMN_COUNT - 1), rows_top + floorf(i / float(COLUMN_COUNT)) * ROW_STEP)
	_put(_large, Vector2(content.x, rows_top) / 2.0, minf(rows_top - 2.0 * LARGE_GAP, LARGE_SIZE), content)
	_set_picture(content)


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
	_large.material_override = Balls.get_look(id)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_main.visible = id != _current
	_paper.queue_redraw()


func _draw_content() -> void:
	_paper._write(Texts.read(NAMES[_shown]), Vector2(SIDE, TITLE_Y), TITLE_SIZE)
	if not _main.visible:
		_paper._write(Texts.read("ball_chosen"), Vector2(_main.position.x + _main.size.x / 2.0, _main.position.y + _main.size.y / 2.0), 22, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)


## The real materials, in one picture: taken when the sheet opens, and again when another ball is shown large.
func _set_picture(content: Vector2) -> void:
	for ball in $Vue/Rangees.get_children():
		ball.free()
	_view.size = content * get_viewport().get_final_transform().get_scale().x
	for tile in _picture.get_children():
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.material_override = Balls.get_look(tile.id)
		ball.rotation = TURN
		_put(ball, tile.get_rect().get_center(), BALL_SIZE, content)
		$Vue/Rangees.add_child(ball)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## middle: from the corner of the picture.
func _put(ball: MeshInstance3D, middle: Vector2, ball_size: float, content: Vector2) -> void:
	var place := middle - content / 2.0
	ball.position = Vector3(place.x, -place.y, 0.0) / content.y  # the camera sees 1 m of height
	ball.scale = Vector3.ONE * ball_size / content.y


class BallTile:
	extends TouchZone

	var id := ""
	var is_shown := false

	func _draw() -> void:
		if is_shown or is_held:
			draw_circle(size / 2.0, size.x / 2.0 + 4.5, NIGHT if is_shown else YELLOW, false, 3.0, true)
