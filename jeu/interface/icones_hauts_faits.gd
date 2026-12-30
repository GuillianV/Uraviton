# The icon of each feat: its drawing on a yellow disc, with the tick of what is won. Drawn for a radius of 16, then scaled: any size is sharp.
# The one who draws needs texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS.
# In the _draw() of any Control: FeatIcons.draw(self, "minute", middle, Style.ROW_ICON_RADIUS). It never takes the finger.
# Only things of the game. The tick hides the bottom right: what matters is at the top left.
class_name FeatIcons
extends RefCounted

const RADIUS := 16.0
const STROKE := 2.7
const TICK_AT := Vector2(11.0, 10.5)
const TICK_RADIUS := 7.2
const TICK_ROOM := 1.7  # cut out of the medal, round the tick
const DRAWING_AT := Vector2(-1.6, -1.6)  # the drawing makes room for the tick
const DRAWING_SCALE := 0.88
const RIM := 16.6  # of 18.2: a thin line of the medal stays round the ground
## Their dozens of small shapes, sent again to the card at each drawing, stop the picture: ready-made in the usual colours. Made by espace/developpeur2/images.sh medailles, again when a drawing changes.
const PICTURES := {
	"arrivee": preload("res://interface/medailles/arrivee.png"),
	"minute": preload("res://interface/medailles/minute.png"),
	"sans_chute": preload("res://interface/medailles/sans_chute.png"),
	"mat_en_vol": preload("res://interface/medailles/mat_en_vol.png"),
	"mur": preload("res://interface/medailles/mur.png"),
	"grand_vol": preload("res://interface/medailles/grand_vol.png"),
}
## The same on the row under the finger: a medal of PAPER on HELD. Made by espace/artiste/medailles_tenues.sh, again when a drawing changes.
const HELD_PICTURES := {
	"arrivee": preload("res://interface/medailles/tenues/arrivee.png"),
	"minute": preload("res://interface/medailles/tenues/minute.png"),
	"sans_chute": preload("res://interface/medailles/tenues/sans_chute.png"),
	"mat_en_vol": preload("res://interface/medailles/tenues/mat_en_vol.png"),
	"mur": preload("res://interface/medailles/tenues/mur.png"),
	"grand_vol": preload("res://interface/medailles/tenues/grand_vol.png"),
}
const PICTURE_HALF := 1.3  # from the middle to its edge, in radius of the medal: the tick goes past it


## feat: its name in GameMemory.feats. is_held: on a row under the finger.
static func draw(on: CanvasItem, feat: String, middle: Vector2, radius: float, is_held := false) -> void:
	var pictures := HELD_PICTURES if is_held else PICTURES
	if feat in pictures:
		on.draw_texture_rect(pictures[feat], Rect2(middle - Vector2.ONE * PICTURE_HALF * radius, 2.0 * Vector2.ONE * PICTURE_HALF * radius), false)
	elif is_held:
		draw_shapes(on, feat, middle, radius, Style.PAPER, Style.HELD)
	else:
		draw_shapes(on, feat, middle, radius)


## behind: the colour under the medal, seen round the tick.
static func draw_shapes(on: CanvasItem, feat: String, middle: Vector2, radius: float, medal := Style.MEDAL, behind := Style.PAPER) -> void:
	var share := radius / RADIUS
	on.draw_circle(middle, radius, medal, true, -1.0, true)
	_draw_thing(_take_pen(on, middle + DRAWING_AT * share, share * DRAWING_SCALE), feat, medal)
	var tick := _take_pen(on, middle + TICK_AT * share, share)
	tick.dot(Vector2.ZERO, TICK_RADIUS + TICK_ROOM, behind)
	tick.dot(Vector2.ZERO, TICK_RADIUS, Style.TICK_DISC)
	tick.line([Vector2(-3.4, 0.3), Vector2(-1.0, 2.8), Vector2(3.5, -2.5)], 2.3, Style.TICK)


static func _take_pen(on: CanvasItem, middle: Vector2, scale: float) -> Pen:
	var pen := Pen.new()
	pen.on = on
	pen.middle = middle
	pen.scale = scale
	return pen


static func _draw_thing(pen: Pen, feat: String, medal: Color) -> void:
	match feat:
		"arrivee":  # the flag of the end
			pen.line([Vector2(-7.5, -11.5), Vector2(-7.5, 11)], 2.6)
			pen.fill([Vector2(-7.5, -11.5), Vector2(-2, -12.2), Vector2(4, -10.8), Vector2(11, -11.6), Vector2(11, 1.6), Vector2(4, 2.4), Vector2(-2, 1.0), Vector2(-7.5, 1.7)])
			pen.star(Vector2(1.9, -4.8), 5.2, medal)
		"mat_en_vol":  # off the ground, against the mast
			pen.line([Vector2(4.6, -12.5), Vector2(4.6, 12)], 2.6)
			pen.fill([Vector2(4.6, -12.5), Vector2(13.5, -12.5), Vector2(13.5, -5.6), Vector2(4.6, -5.6)])
			pen.dot(Vector2(-1.0, -3.4), 4.2)
			pen.land([Vector2(-20, 10), Vector2(20, 10), Vector2(20, 20), Vector2(-20, 20)])
			for spot: Vector2 in [Vector2(-11.6, 6.2), Vector2(-9.6, 2.4), Vector2(-7.0, -0.6)]:
				pen.dot(spot, 1.2)
		"mur":  # over the wall
			pen.fill([Vector2(-7, 0.5), Vector2(5, 0.5), Vector2(5, 13), Vector2(-7, 13)])
			for joint: Array in [[Vector2(-8, 6.6), Vector2(6, 6.6)], [Vector2(-1, -0.5), Vector2(-1, 6.6)], [Vector2(-4, 6.6), Vector2(-4, 14)], [Vector2(2, 6.6), Vector2(2, 14)]]:
				pen.line(joint, 1.6, medal)
			pen.dot(Vector2(-1.0, -7.4), 4.0)
			for spot: Vector2 in [Vector2(-12.6, 3.0), Vector2(-11.0, -1.4), Vector2(-8.0, -5.0), Vector2(6.0, -5.0), Vector2(9.0, -1.4)]:
				pen.dot(spot, 1.2)
		"minute":
			pen.ring(Vector2(0, 1.5), 7.8)
			pen.line([Vector2(0, -7), Vector2(0, -10)])
			pen.line([Vector2(-3, -10.6), Vector2(3, -10.6)])
			pen.line([Vector2(0, 1.5), Vector2(3.2, -2.2)])
		"sans_chute":  # over the hole
			pen.land([Vector2(-20, 1), Vector2(-5, 1), Vector2(-5, 20), Vector2(-20, 20)])
			pen.land([Vector2(5.5, 1), Vector2(20, 1), Vector2(20, 20), Vector2(5.5, 20)])
			pen.dot(Vector2(2.0, -6.6), 3.8)
			pen.arc(Vector2(0.5, 4), 11.5, 205, 247, 2.0)
		"grand_vol":  # far from the ramp
			pen.land([Vector2(-20, 11), Vector2(-6, 2.5), Vector2(-6, 20), Vector2(-20, 20)])
			for spot: Vector2 in [Vector2(-7.4, -3.6), Vector2(-4.6, -7.2), Vector2(-0.8, -9.4), Vector2(3.4, -9.6)]:
				pen.dot(spot, 1.2)
			pen.dot(Vector2(9.4, -6.6), 3.8)
		_:
			push_error("no drawing for the feat " + feat)


class Pen:
	extends RefCounted

	const EDGE := 0.8  # the smooth line round a shape

	var on: CanvasItem
	var middle := Vector2.ZERO
	var scale := 1.0

	func put(point: Vector2) -> Vector2:
		return middle + point * scale

	func dot(at: Vector2, radius: float, ink := Style.INK) -> void:
		on.draw_circle(put(at), radius * scale, ink, true, -1.0, true)

	func ring(at: Vector2, radius: float) -> void:
		on.draw_circle(put(at), radius * scale, Style.INK, false, STROKE * scale, true)

	func arc(at: Vector2, radius: float, from: float, to: float, width: float) -> void:
		on.draw_arc(put(at), radius * scale, deg_to_rad(from), deg_to_rad(to), 32, Style.INK, width * scale, true)

	func star(at: Vector2, radius: float, ink: Color) -> void:
		var shape := PackedVector2Array()
		for i in 10:
			shape.append(put(at + Vector2.UP.rotated(i * PI / 5.0) * radius * (0.48 if i % 2 else 1.0)))
		on.draw_colored_polygon(shape, ink)

	## With round ends. One shape for each part: a line and its two discs do not have the same width on the screen.
	func line(points: Array, width := STROKE, ink := Style.INK) -> void:
		for i in points.size() - 1:
			var from: Vector2 = points[i]
			var ahead := from.direction_to(points[i + 1])
			var shape: Array = []
			for step in 18:
				var turned := ahead.rotated(PI / 2.0 + PI * (step % 9) / 8.0 + (0.0 if step < 9 else PI))
				shape.append((from if step < 9 else points[i + 1]) + turned * (width - EDGE) / 2.0)
			fill(shape, ink)

	func fill(points: Array, ink := Style.INK) -> void:
		var shape := PackedVector2Array()
		for point: Vector2 in points:
			shape.append(put(point))
		on.draw_colored_polygon(shape, ink)
		shape.append(shape[0])
		on.draw_polyline(shape, ink, EDGE * scale, true)

	## Ground that goes to the rim of the medal.
	func land(points: Array) -> void:
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array(points), _get_rim()):
			fill(Array(piece))

	func _get_rim() -> PackedVector2Array:
		var rim := PackedVector2Array()
		for i in 48:
			rim.append(-DRAWING_AT / DRAWING_SCALE + Vector2.from_angle(TAU * i / 48.0) * RIM)
		return rim
