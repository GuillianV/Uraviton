# The card of a feat, at the end of a game: its medal, « Déverrouillé », its sentence as in the list, and the Uravi that it gives. A simple drawing: it never takes the finger.
class_name FeatCard
extends Control

## Ready before the game begins: nothing heavy is made while it is played. Made by espace/developpeur2/images.sh boules, again when a ball changes (its head tells how).
const PICTURES := {
	"jaune": preload("res://art/boules/images/jaune.png"),
	"bleue": preload("res://art/boules/images/bleue.png"),
	"pasteque": preload("res://art/boules/images/pasteque.png"),
	"ballon": preload("res://art/boules/images/ballon.png"),
	"agate": preload("res://art/boules/images/agate.png"),
	"galet": preload("res://art/boules/images/galet.png"),
}

var feat := ""

var _look := {}
var _lines := PackedStringArray()
var _picture: TextureRect  # null when the feat gives no Uravi


func _init(won: String) -> void:
	feat = won
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Feats.ALL[feat].ball:
		_picture = TextureRect.new()
		_picture.texture = PICTURES[Feats.ALL[feat].ball]
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_picture.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(_picture)


## Style.CARD_NORMAL or CARD_SMALL. In the tree, once the card has its size.
func set_look(look: Dictionary) -> void:
	_look = look
	_lines = cut(Texts.read(Feats.ALL[feat].text), look.title_size, get_title_width())
	if _picture:
		_picture.size = Vector2.ONE * look.ball
		_picture.position = Vector2(size.x - Style.CARD_BALL_SIDE - look.ball, (size.y - look.ball) / 2.0)
	queue_redraw()


## The room for the title.
func get_title_width() -> float:
	return size.x - _look.text_x - Style.CARD_BALL_SIDE - (_look.ball + Style.CARD_BALL_GAP if _picture else 0.0)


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


func _draw() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Style.PAPER
	plate.border_color = Style.INK
	plate.set_border_width_all(roundi(Style.CARD_LINE_WIDTH))
	plate.set_corner_radius_all(roundi(Style.CARD_CORNER))
	plate.corner_detail = 12
	draw_style_box(plate, Rect2(Vector2.ZERO, size))
	FeatIcons.draw(self, Feats.ALL[feat].icon, Vector2(_look.icon_x, size.y / 2.0), _look.icon_radius)
	var y: float = (size.y - Style.CARD_WORD_HEIGHT - _lines.size() * _look.title_step) / 2.0 + Style.CARD_WORD_HEIGHT
	_write(Texts.read("card_unlocked"), y, Style.CARD_WORD_SIZE)
	for line in _lines:
		y += _look.title_step
		_write(line, y, _look.title_size)


func _write(text: String, y: float, text_size: int) -> void:
	draw_string(TouchZone.FONT, Vector2(_look.text_x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Style.INK)
