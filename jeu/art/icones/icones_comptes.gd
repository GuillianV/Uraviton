# The icons of accounts and friends: "copy", "pen", "account", "tick". Same line as those of TouchButton: 3.5 wide, round ends. Drawn for a round button of 52.
# In the _draw() of any Control: AccountIcons.draw(self, "copy", middle). At most three shapes each. It never takes the finger.
# The tick of "Copié" is NIGHT; the one of a feat won, on green, stays in FeatIcons.
class_name AccountIcons
extends RefCounted

const STROKE := 3.5
const EDGE := 0.8  # the smooth line round a shape, part of the stroke
const FINE := 32.0  # Geometry2D rounds an end by steps of a fixed size: worked out this much larger
const SHEET := Vector2(15.0, 18.0)  # of "copy"
const SHEET_CORNER := 4.0
const SHEET_STEP := Vector2(7.0, -6.5)  # from the front sheet to the one behind


## ink: CREAM on a dark button. scale: 1 in a button of 52.
static func draw(on: CanvasItem, icon: String, middle: Vector2, ink := TouchZone.NIGHT, scale := 1.0) -> void:
	var place := Transform2D(0.0, Vector2.ONE * scale, 0.0, middle)
	match icon:
		"tick":
			_draw_line(on, place, [Vector2(-10, 0.5), Vector2(-3, 7.5), Vector2(10.5, -7.5)], ink)
		"copy":  # the sheet behind stops where the front one hides it
			var corner := Vector2(-SHEET.x - SHEET_STEP.x, -SHEET.y - SHEET_STEP.y) / 2.0
			_draw_loop(on, place, _get_sheet(corner), ink)
			var behind := _get_sheet(corner + SHEET_STEP).slice(0, 15)
			behind.push_front(corner + Vector2(SHEET_STEP.x, 0.0))
			behind.append(corner + Vector2(SHEET.x, SHEET.y + SHEET_STEP.y))
			_draw_line(on, place, behind, ink)
		"pen":
			var leaning := place * Transform2D(PI / 4.0, Vector2(1, -1))
			_draw_loop(on, leaning, [Vector2(-4.5, 8), Vector2(-4.5, -13), Vector2(4.5, -13), Vector2(4.5, 8), Vector2(0, 15)], ink)
			_draw_line(on, leaning, [Vector2(-4.5, -7), Vector2(4.5, -7)], ink)
		"account":
			on.draw_circle(place * Vector2(0, -6.5), 5.5 * scale, ink, false, STROKE * scale, true)
			var shoulders: Array = []
			for i in 25:
				shoulders.append(Vector2(0, 12.5) + Vector2.from_angle(PI + PI * i / 24.0) * Vector2(11.0, 9.5))
			_draw_line(on, place, shoulders, ink)
		_:
			push_error("no icon " + icon)


## Clockwise, from the end of the left side: five points for each corner.
static func _get_sheet(corner: Vector2) -> Array:
	var points: Array = []
	for i in 4:
		var turn: Vector2 = corner + Vector2(SHEET_CORNER, SHEET_CORNER) + (SHEET - Vector2.ONE * 2.0 * SHEET_CORNER) * [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN][i]
		for step in 5:
			points.append(turn + Vector2.from_angle(PI + (i + step / 4.0) * PI / 2.0) * SHEET_CORNER)
	return points


## One shape, round ends and round corners.
static func _draw_line(on: CanvasItem, place: Transform2D, points: Array, ink: Color) -> void:
	var larger := Transform2D.IDENTITY.scaled(Vector2.ONE * FINE)
	for shape in Geometry2D.offset_polyline(larger * PackedVector2Array(points), (STROKE - EDGE) / 2.0 * FINE, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		var placed := place * larger.affine_inverse() * shape
		on.draw_colored_polygon(placed, ink)
		placed.append(placed[0])
		on.draw_polyline(placed, ink, EDGE * place.get_scale().x, true)


static func _draw_loop(on: CanvasItem, place: Transform2D, points: Array, ink: Color) -> void:
	var placed := place * PackedVector2Array(points)
	placed.append(placed[0])
	on.draw_polyline(placed, ink, STROKE * place.get_scale().x, true)
