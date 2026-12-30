# The card of a new feat at the end of a game: at the top, where the time of the game was, so that the sheet stays low and the ball in view. The name is invented.
extends TouchZone

const PAPER := Color("f7edd6")


func _draw() -> void:
	var plate := Rect2(18.0, 26.0, size.x - 36.0, 78.0)
	var middle := plate.position + Vector2(44.0, 39.0)
	_draw_plate(plate, PAPER, 20.0, NIGHT)
	draw_circle(middle, 25.0, YELLOW, true, -1.0, true)
	var points := PackedVector2Array()
	for point in 10:
		points.append(middle + Vector2.UP.rotated(point * PI / 5.0) * (16.0 if point % 2 == 0 else 7.5))
	draw_colored_polygon(points, Color("fff6df"))
	_write("Nouveau haut fait", plate.position + Vector2(84, 26), 19)
	_write("Saluer les mouettes", plate.position + Vector2(84, 53), 23)
