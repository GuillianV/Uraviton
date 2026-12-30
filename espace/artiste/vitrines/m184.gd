# The four icons of the accounts beside those of today, on a light and a dark button, then in the middle of a line. For our pictures only.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/m184.tscn 0.3
extends TouchZone

const ICONS: Array[String] = ["copy", "pen", "account", "tick"]


func _ready() -> void:
	GameScreen.density = 3.0
	set_anchors_preset(PRESET_FULL_RECT)
	for i in 5:
		var button := TouchButton.new()
		button.drawing = [TouchButton.Drawing.RESTART, TouchButton.Drawing.SOUND, TouchButton.Drawing.ISLAND, TouchButton.Drawing.GEAR, TouchButton.Drawing.ARROW][i]
		button.position = Vector2(15.0 + i * 74.0, 270.0)
		button.size = Vector2(64.0, 64.0)
		add_child(button)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), CREAM)
	for i in ICONS.size():
		var x := 50.0 + i * 95.0
		for row in 2:
			var middle := Vector2(x, 60.0 + row * 80.0)
			draw_circle(middle, 26.0, NIGHT, true, -1.0, true)
			if row == 0:
				draw_circle(middle, 24.0, CREAM, true, -1.0, true)
			AccountIcons.draw(self, ICONS[i], middle, CREAM if row else NIGHT)
		AccountIcons.draw(self, ICONS[i], Vector2(x, 210.0), NIGHT, 0.7)
		AccountIcons.draw(self, ICONS[i], Vector2(x, 480.0), NIGHT, 3.0)
