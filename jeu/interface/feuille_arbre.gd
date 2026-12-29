# The sheet of the tree: the feats that the player has. Nothing about the others, not even how many there are.
extends Sheet

const TEXTS := {
	"arrivee": "Finir un niveau",
	"minute": "Finir Le jardin en moins d’une minute",
	"sans_chute": "Finir Le jardin sans tomber",
	"mat_en_vol": "Toucher un mât en plein saut",
	"mur": "Passer par-dessus un mur",
	"grand_vol": "Voler plus de 40 mètres",
}
const TOP := 61.0
const ROW_HEIGHT := 47.0
const SHORT_ROW_HEIGHT := 41.0
const LINE_HEIGHT := 21.0
const STAR_RADIUS := 15.0
const STAR := Color("fff6df")

var _feats: Array[String] = []
var _row_height := ROW_HEIGHT


## In the order they were obtained: GameMemory.feats.
func show_feats(feats: Array[String]) -> void:
	_feats = feats.filter(func(feat: String) -> bool: return feat in TEXTS)
	_row_height = SHORT_ROW_HEIGHT if _is_screen_short() else ROW_HEIGHT
	_open(TOP + (_feats.size() * _row_height if _feats else 2 * LINE_HEIGHT) - 10.0)


func _draw_content() -> void:
	_paper._write("Tes hauts faits", Vector2(SIDE, TITLE_Y), TITLE_SIZE)
	if not _feats:
		_paper._write("Rien pour l’instant.", Vector2(SIDE, TOP + 0.5 * LINE_HEIGHT), TEXT_SIZE)
		_paper._write("Ils se découvrent en jouant.", Vector2(SIDE, TOP + 1.5 * LINE_HEIGHT), TEXT_SIZE)
	for i in _feats.size():
		var middle := Vector2(SIDE + 17.0, TOP + (i + 0.5) * _row_height)
		_paper.draw_circle(middle, STAR_RADIUS, TouchZone.YELLOW, true, -1.0, true)
		var points := PackedVector2Array()
		for point in 11:
			points.append(middle + Vector2.UP.rotated(point * PI / 5.0) * (9.5 if point % 2 == 0 else 4.4))
		_paper.draw_colored_polygon(points.slice(0, 10), STAR)
		_paper.draw_polyline(points, STAR, 1.0, true)
		_paper._write(TEXTS[_feats[i]], Vector2(SIDE + 46.0, middle.y), TEXT_SIZE)
