# The sheet of the feats with 34 of them: the tree that was touched comes first. Every name is invented for the picture.
extends Sheet

const TOP := 60.0
const LABEL_HEIGHT := 25.0
const CELL := Vector2(58.3, 48.0)  # a thumb: 48 at least
const GROUPS: Array[Array] = [["Toute l’île", 12, 6], ["Premier îlot", 11, 5], ["Deuxième îlot", 11, 6]]  # name, how many, how many won
const STAR := Color("fff6df")
const BUD := Color("cfe68a")
const BUD_EDGE := Color("4f8a3a")

var _chosen := 0


func show_all(chosen: int) -> void:
	_chosen = chosen
	_main.hide()
	_open(TOP + GROUPS.size() * (LABEL_HEIGHT + 2.0 * CELL.y), 12.0)


func _draw_content() -> void:
	_paper._write("Tes hauts faits", Vector2(SIDE, TITLE_Y - 3.0), TITLE_SIZE)
	var y := TOP
	for group in GROUPS:
		_paper._write(group[0], Vector2(SIDE, y + 10.0), TEXT_SIZE)
		y += LABEL_HEIGHT
		for i: int in group[1]:
			var middle := Vector2(SIDE + (i % 6 + 0.5) * CELL.x, y + (i / 6 + 0.5) * CELL.y)
			if i < group[2]:
				_draw_medal(middle, 17.0)
			else:
				_draw_bud(middle, 12.5)
			if group == GROUPS[0] and i == _chosen:
				_paper.draw_arc(middle, 22.0, 0.0, TAU, 48, TouchZone.NIGHT, 2.5, true)
		y += 2.0 * CELL.y
	var plate := Rect2(106.0, height - BUTTONS_HEIGHT, _paper.size.x - 124.0, 68.0)
	_paper._draw_plate(plate, Color("ecdcb4"), 16.0)
	var told := ["Réveiller le phare", "Toute l’île"] if _chosen < GROUPS[0][2] else ["Encore caché", "Il se découvre en jouant."]
	_paper._write(told[0], plate.position + Vector2(18, 24), 21)
	_paper._write(told[1], plate.position + Vector2(18, 48), TEXT_SIZE)


func _draw_medal(at: Vector2, radius: float) -> void:
	_paper.draw_circle(at, radius, TouchZone.YELLOW, true, -1.0, true)
	var points := PackedVector2Array()
	for point in 11:
		points.append(at + Vector2.UP.rotated(point * PI / 5.0) * radius * (0.64 if point % 2 == 0 else 0.3))
	_paper.draw_colored_polygon(points.slice(0, 10), STAR)
	_paper.draw_polyline(points, STAR, 1.0, true)


## The same drop as on the tree.
func _draw_bud(at: Vector2, half: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for step in 25:
		var along := step / 24.0
		var out := half * 0.72 * pow(sin(PI * pow(along, 0.68)), 0.75)
		right.append(at + Vector2(out, half - along * 2.0 * half))
		left.append(at + Vector2(-out, half - along * 2.0 * half))
	left.reverse()
	var points := right + left
	_paper.draw_colored_polygon(right.slice(0, 24) + left.slice(0, 24), BUD)
	_paper.draw_polyline(points, BUD_EDGE, 1.8, true)
