# The card of a feat, at the top of the end of a game: its medal and its sentence, as in the list. A simple drawing: it never takes the finger.
class_name FeatCard
extends Control

const RISE_S := 0.3

var _feat := ""
var _lines := PackedStringArray()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## Above the screen, ready for slide(). "": no card.
func set_feat(feat: String) -> void:
	_feat = feat
	visible = feat != ""
	if feat:
		_lines = cut(Texts.read(Feats.ALL[feat].text), Style.CARD_TEXT_SIZE, GameScreen.WIDTH - 2.0 * Style.CARD_MARGIN - Style.CARD_TEXT_X - Style.CARD_TEXT_END)
	_place(-Style.CARD_HEIGHT)
	queue_redraw()


## Adds its way down to this tween.
func slide(move: Tween) -> void:
	move.tween_method(_place, -Style.CARD_HEIGHT, Style.CARD_TOP, RISE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## In two lines when one is too long, as equal as can be.
static func cut(text: String, text_size: int, width: float) -> PackedStringArray:
	if _measure(text, text_size) <= width:
		return [text]
	var words := text.split(" ")
	var best := PackedStringArray([text])
	var least := INF
	for i in range(1, words.size()):
		var pair := PackedStringArray([" ".join(words.slice(0, i)), " ".join(words.slice(i))])
		var widest := maxf(_measure(pair[0], text_size), _measure(pair[1], text_size))
		if widest < least:
			least = widest
			best = pair
	return best


static func _measure(text: String, text_size: int) -> float:
	return TouchZone.FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x


func _place(top: float) -> void:
	offset_top = top
	offset_bottom = top + Style.CARD_HEIGHT


func _draw() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Style.PAPER
	plate.border_color = Style.INK
	plate.set_border_width_all(roundi(Style.CARD_LINE_WIDTH))
	plate.set_corner_radius_all(roundi(Style.CARD_CORNER))
	plate.corner_detail = 12
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	FeatIcons.draw(self, Feats.ALL[_feat].icon, Style.CARD_ICON_AT, Style.CARD_ICON_RADIUS)
	var font := TouchZone.FONT
	var first_y := (size.y - (_lines.size() - 1) * Style.CARD_TEXT_STEP + font.get_ascent(Style.CARD_TEXT_SIZE) - font.get_descent(Style.CARD_TEXT_SIZE)) / 2.0
	for i in _lines.size():
		draw_string(font, Vector2(Style.CARD_TEXT_X, first_y + i * Style.CARD_TEXT_STEP), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, Style.CARD_TEXT_SIZE, Style.INK)
