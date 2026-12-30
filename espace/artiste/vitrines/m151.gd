# The six icons of the feats: at the sizes of the list, of the detail and large; held; on a dark ground. For our pictures only.
extends TouchZone

const FEATS: Array[String] = ["arrivee", "mat_en_vol", "mur", "minute", "sans_chute", "grand_vol"]


func _ready() -> void:
	GameScreen.density = 3.0
	set_anchors_preset(PRESET_FULL_RECT)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.PAPER)
	for i in FEATS.size():
		var y := 60.0 + i * 100.0
		FeatIcons.draw(self, FEATS[i], Vector2(30.0, y), Style.ROW_ICON_RADIUS)
		FeatIcons.draw(self, FEATS[i], Vector2(90.0, y), Style.DETAIL_ICON_RADIUS)
		FeatIcons.draw(self, FEATS[i], Vector2(180.0, y), 46.0)
		draw_rect(Rect2(250.0, y - 26.0, 140.0, 52.0), Style.HELD)
		FeatIcons.draw(self, FEATS[i], Vector2(290.0, y), Style.ROW_ICON_RADIUS, Style.PAPER, Style.HELD)
