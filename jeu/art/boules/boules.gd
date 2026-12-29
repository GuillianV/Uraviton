# The balls of the game: their names, in the order they are shown, and how they look. They all roll the same.
# The names go through BallWord.fill (interface/mot.gd) before they are written: {e} follows the word for a ball.
class_name Balls

const NAMES := {
	"rouge": "Rouge",
	"jaune": "Jaune",
	"bleue": "Bleu{e}",
	"pasteque": "Pastèque",
	"ballon": "Ballon de plage",
	"agate": "Agate",
	"galet": "Galet",
}


## A ball that does not exist looks like the red one.
static func get_look(id: String) -> Material:
	return load("res://art/boules/%s.tres" % (id if id in NAMES else "rouge"))
