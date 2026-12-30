# One feat: the sentence, the level, the day, the best number and the Uravi, when there is one. A line without content is not written.
extends Sheet

const LINE := Color("e6d8b6")
const BALL := 58.0
const PHRASE_SIZE := 24
const PHRASE_X := 86.0
const PHRASE_LINE := 29.0

var _words := {}
var _case := {}
var _lines := PackedStringArray()
var _facts_y := 0.0
var _arrow := Control.new()


func show_feat(case: Dictionary, words: Dictionary) -> void:
	_words = words
	_case = case
	var text := ""
	for line: Dictionary in words.examples_level + words.examples_anywhere:
		if line.id == case.feat:
			text = line.text
	_lines = cut(_paper, text, PHRASE_SIZE, GameScreen.WIDTH - PHRASE_X - SIDE)
	_facts_y = 92.0 if _lines.size() == 1 else 104.0
	_main.hide()
	_back.drawing = TouchButton.Drawing.NONE
	_arrow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arrow.draw.connect(_draw_arrow)
	_back.add_child(_arrow)
	var bottom := _facts_y + 44.0
	if case.best:
		bottom += 58.0
	if case.ball:
		add_child(BallPicture.make(_paper, case.ball, BALL, Vector2(GameScreen.WIDTH - SIDE - BALL / 2.0, bottom + 39.0)))
		bottom += 78.0
	_open(bottom, 14.0)


## Two lines when one is not enough, as even as possible.
static func cut(on: TouchZone, text: String, text_size: int, width: float) -> PackedStringArray:
	if on._measure(text, text_size) <= width:
		return [text]
	var words := text.split(" ")
	var best := PackedStringArray()
	var least := INF
	for i in range(1, words.size()):
		var pair := PackedStringArray([" ".join(words.slice(0, i)), " ".join(words.slice(i))])
		var wide := maxf(on._measure(pair[0], text_size), on._measure(pair[1], text_size))
		if wide < least:
			least = wide
			best = pair
	return best


func _draw_content() -> void:
	ExampleIcons.draw(_paper, _case.feat, Vector2(SIDE + 26.0, 46.0), 26.0)
	for i in _lines.size():
		_paper._write(_lines[i], Vector2(PHRASE_X, 46.0 + (i - (_lines.size() - 1) / 2.0) * PHRASE_LINE), PHRASE_SIZE)
	var right := _paper.size.x - SIDE
	var y := _facts_y
	_draw_line(y)
	_paper._write(_case.level, Vector2(SIDE, y + 22.0), 19)
	_paper._write(_case.day, Vector2(right, y + 22.0), 19, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	y += 44.0
	if _case.best:
		_draw_line(y)
		_paper._write(_words.words.detail_best, Vector2(SIDE, y + 29.0), 19)
		_paper._write(_case.best, Vector2(right, y + 29.0), 32, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
		y += 58.0
	if _case.ball:
		_draw_line(y)
		_paper._write(_words.words.detail_ball, Vector2(SIDE, y + 39.0), 19)


func _draw_line(y: float) -> void:
	_paper.draw_rect(Rect2(SIDE, y, _paper.size.x - 2.0 * SIDE, 2.0), LINE)


## Back to the list, not to the island.
func _draw_arrow() -> void:
	var middle := Vector2(_back.size.x / 2.0, TouchButton.CAPTION_PLATE / 2.0)
	_arrow.draw_line(middle + Vector2(-11, 0), middle + Vector2(13, 0), TouchZone.NIGHT, 4.0, true)
	_arrow.draw_polyline(PackedVector2Array([middle + Vector2(-2, -10), middle + Vector2(-12, 0), middle + Vector2(-2, 10)]), TouchZone.NIGHT, 4.0, true)
