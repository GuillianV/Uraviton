# The picture of one Uravi on a sheet, with the light and the side of the workshop. Ready-made: nothing in 3D is drawn while the game is played.
# Made by espace/developpeur2/images.sh boules, again when a ball changes.
class_name UraviPicture
extends TextureRect

const PICTURES := {
	"rouge": preload("res://art/boules/images/grand/rouge.png"),
	"jaune": preload("res://art/boules/images/grand/jaune.png"),
	"bleue": preload("res://art/boules/images/grand/bleue.png"),
	"pasteque": preload("res://art/boules/images/grand/pasteque.png"),
	"ballon": preload("res://art/boules/images/grand/ballon.png"),
	"agate": preload("res://art/boules/images/grand/agate.png"),
	"galet": preload("res://art/boules/images/grand/galet.png"),
}
const BALL_SHARE := 0.98  # of the picture


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	expand_mode = EXPAND_IGNORE_SIZE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_ball(id: String) -> void:
	texture = PICTURES[id if id in PICTURES else "rouge"]


## ball_size: the ball alone, without the edge of its picture.
func put(middle: Vector2, ball_size: float) -> void:
	size = Vector2.ONE * ball_size / BALL_SHARE
	position = middle - size / 2.0
