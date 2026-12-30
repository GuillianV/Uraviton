# The card of the feat at the end of a game: the same medal and the same sentence as in the list, nothing else, and the Uravi when one is won. At the top, so that the sheet stays low and the ball in view.
extends TouchZone

const DETAIL := preload("res://vitrines/m114/detail.gd")
const MARGIN := 18.0
const TOP := 26.0
const LINE := Color("e6d8b6")
const RADIUS := 26.0
const TEXT_X := 80.0
const TEXT_SIZE := 22
const BALL := 52.0

var _feat := ""
var _lines := PackedStringArray()
var _ball_text := ""
var _plate := Rect2()


func show_feat(feat: String, text: String, ball: String, ball_text: String) -> void:
	_feat = feat
	var width := GameScreen.WIDTH - 2.0 * MARGIN
	_lines = DETAIL.cut(self, text, TEXT_SIZE, width - TEXT_X - 14.0)
	_plate = Rect2(get_viewport().get_visible_rect().size.x - MARGIN - width, TOP, width, 78.0)
	if ball:
		_ball_text = ball_text
		add_child(BallPicture.make(self, ball, BALL, Vector2(_plate.end.x - 16.0 - BALL / 2.0, _plate.end.y + 32.0)))
		_plate.size.y += 66.0
	queue_redraw()


func _draw() -> void:
	_draw_plate(_plate, CREAM, 20.0, NIGHT)
	ExampleIcons.draw(self, _feat, _plate.position + Vector2(42.0, 39.0), RADIUS)
	for i in _lines.size():
		_write(_lines[i], _plate.position + Vector2(TEXT_X, 39.0 + (i - (_lines.size() - 1) / 2.0) * 26.0), TEXT_SIZE)
	if _ball_text:
		draw_rect(Rect2(_plate.position + Vector2(16.0, 78.0), Vector2(_plate.size.x - 32.0, 2.0)), LINE)
		_write(_ball_text, _plate.position + Vector2(16.0, 111.0), 19)
