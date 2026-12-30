# The balls of the game: their names, in the order they are shown, and how they look. They all roll the same.
class_name Balls

## ball -> its name, for Texts.read
const NAMES := {
	"rouge": "ball_red",
	"jaune": "ball_yellow",
	"bleue": "ball_blue",
	"pasteque": "ball_watermelon",
	"ballon": "ball_beach",
	"agate": "ball_agate",
	"galet": "ball_pebble",
}

## Read with the game, never while it is played.
const LOOKS := {
	"rouge": preload("res://art/boules/rouge.tres"),
	"jaune": preload("res://art/boules/jaune.tres"),
	"bleue": preload("res://art/boules/bleue.tres"),
	"pasteque": preload("res://art/boules/pasteque.tres"),
	"ballon": preload("res://art/boules/ballon.tres"),
	"agate": preload("res://art/boules/agate.tres"),
	"galet": preload("res://art/boules/galet.tres"),
}


## A ball that does not exist looks like the red one.
static func get_look(id: String) -> Material:
	return LOOKS[id if id in NAMES else "rouge"]
