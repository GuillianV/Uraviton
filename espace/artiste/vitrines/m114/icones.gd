# The sixteen drawings of the feats, one for each real thing of the game, dark on a yellow medal, with the tick of what is won. Drawn for a radius of 16, then scaled.
# Which one: the field « thing » of docs/textes/hauts_faits.json. Never a thing that the game does not have.
class_name FeatIcons
extends RefCounted

const RADIUS := 16.0
const STROKE := 2.7
const GREEN := Color("1f8a3b")
const TICK_AT := Vector2(11.0, 10.5)
const TICK_RADIUS := 7.2
const DRAWING_AT := Vector2(-1.6, -1.6)  # the drawing makes room for the tick
const DRAWING_SCALE := 0.88
const RIM := 16.6  # of 18.2: a thin line of the medal stays round the ground
const THINGS: Array[String] = ["chrono", "mat", "mur", "bloc", "trou", "tremplin", "montee", "descente", "virage", "etroit", "raccourci", "uravi", "doigt", "chute", "distance", "calendrier"]

static var _things := {}  # feat -> thing, in the order of the json


## In the order of the rows inside a level.
static func get_feats() -> Array:
	if _things.is_empty():
		var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MOTS")))
		for line: Dictionary in words.examples_level + words.examples_anywhere:
			_things[line.id] = line.thing
	return _things.keys()


static func find_thing(feat: String) -> String:
	if feat not in get_feats():
		push_error("no thing for " + feat)
	return _things.get(feat, "")


static func draw(on: TouchZone, feat: String, middle: Vector2, radius: float, medal := TouchZone.YELLOW, paper := TouchZone.CREAM) -> void:
	draw_medal(on, find_thing(feat), middle, radius, medal, paper)


## paper: what is behind the medal, it cuts the tick out.
static func draw_medal(on: TouchZone, thing: String, middle: Vector2, radius: float, medal := TouchZone.YELLOW, paper := TouchZone.CREAM) -> void:
	var share := radius / RADIUS
	on.draw_circle(middle, radius, medal, true, -1.0, true)
	draw_thing(on, thing, middle + DRAWING_AT * share, radius * DRAWING_SCALE, medal)
	var at := middle + TICK_AT * share
	on.draw_circle(at, (TICK_RADIUS + 1.7) * share, paper, true, -1.0, true)
	on.draw_circle(at, TICK_RADIUS * share, GREEN, true, -1.0, true)
	var pen := Pen.new()
	pen.on = on
	pen.middle = at
	pen.scale = share
	pen.line([Vector2(-3.4, 0.3), Vector2(-1.0, 2.8), Vector2(3.5, -2.5)], 2.3, Color.WHITE)


static func draw_thing(on: TouchZone, thing: String, middle: Vector2, radius: float, medal := TouchZone.YELLOW) -> void:
	var pen := Pen.new()
	pen.on = on
	pen.middle = middle
	pen.scale = radius / RADIUS
	match thing:
		"chrono":
			pen.ring(Vector2(0, 1.5), 7.8)
			pen.line([Vector2(0, -7), Vector2(0, -10)])
			pen.line([Vector2(-3, -10.6), Vector2(3, -10.6)])
			pen.line([Vector2(0, 1.5), Vector2(3.2, -2.2)])
		"mat":
			pen.line([Vector2(-7.5, -11.5), Vector2(-7.5, 11)], 2.6)
			pen.fill([Vector2(-7.5, -11.5), Vector2(-2, -12.2), Vector2(4, -10.8), Vector2(11, -11.6), Vector2(11, 1.6), Vector2(4, 2.4), Vector2(-2, 1.0), Vector2(-7.5, 1.7)])
			pen.star(Vector2(1.9, -4.8), 5.2, medal)
		"mur":
			pen.fill([Vector2(-12, -6), Vector2(12, -6), Vector2(12, 7), Vector2(-12, 7)])
			for joint: Array in [[Vector2(-13, 0.4), Vector2(13, 0.4)], [Vector2(-4.6, -7), Vector2(-4.6, 0.4)], [Vector2(4.4, -7), Vector2(4.4, 0.4)], [Vector2(-8.2, 0.4), Vector2(-8.2, 8)], [Vector2(0, 0.4), Vector2(0, 8)]]:
				pen.line(joint, 1.6, medal)
		"bloc":
			# Two flat pale blocks, seen from behind, and the Uravi in the passage.
			for side: float in [-1.0, 1.0]:
				pen.fill([Vector2(side * 14.5, -1.5), Vector2(side * 5.8, -1.5), Vector2(side * 5.8, 4), Vector2(side * 14.5, 4)])
				pen.fill([Vector2(side * 14.5, -1.5), Vector2(side * 5.8, -1.5), Vector2(side * 5.0, -8.6), Vector2(side * 12.4, -8.6)])
				pen.fill([Vector2(side * 13.0, -2.6), Vector2(side * 6.9, -2.6), Vector2(side * 6.2, -7.3), Vector2(side * 11.7, -7.3)], TouchZone.CREAM)
			pen.dot(Vector2(0, -3), 3.7)
			for step in 3:
				pen.dot(Vector2(0, 4 + step * 3.6), 1.1)
		"trou":
			pen.land([Vector2(-20, 1), Vector2(-5, 1), Vector2(-5, 20), Vector2(-20, 20)])
			pen.land([Vector2(5.5, 1), Vector2(20, 1), Vector2(20, 20), Vector2(5.5, 20)])
			pen.dot(Vector2(2.0, -6.6), 3.8)
			pen.arc(Vector2(0.5, 4), 11.5, 205, 247, 2.0)
		"tremplin":
			pen.land([Vector2(-20, 13), Vector2(3, 1), Vector2(3, 20), Vector2(-20, 20)])
			pen.dot(Vector2(8, -7), 3.8)
			pen.line([Vector2(-8.5, 1.2), Vector2(1.6, -4.1)], 2.0)
		"montee":
			pen.land([Vector2(-20, 15), Vector2(5, -2), Vector2(20, -2), Vector2(20, 20), Vector2(-20, 20)])
			pen.dot(Vector2(-8.6, 1.4), 3.8)
			pen.arrow(Vector2(-3.4, -3.2), Vector2(6.6, -10.0))
		"descente":
			pen.land([Vector2(-20, -2), Vector2(-5, -2), Vector2(20, 15), Vector2(20, 20), Vector2(-20, 20)])
			pen.dot(Vector2(-4.6, -7.0), 3.8)
			pen.arrow(Vector2(1.6, -4.2), Vector2(11.6, 2.6))
		"virage":
			var outside := pen.get_bend(Vector2(6, 6), 15.0)
			var inside := pen.get_bend(Vector2(6, 6), 4.5)
			inside.reverse()
			pen.land(outside + inside, TouchZone.CREAM)
			pen.edge(outside)
			pen.edge(inside)
			pen.dot(Vector2(-1.4, -0.6), 3.4)
		"etroit":
			# From behind: the pale way, the void on both sides.
			pen.land([Vector2(-20, -8), Vector2(20, -8), Vector2(20, 20), Vector2(-20, 20)])
			pen.land([Vector2(-1.5, -8), Vector2(1.5, -8), Vector2(7.5, 20), Vector2(-7.5, 20)], TouchZone.CREAM)
			pen.dot(Vector2(0, 6), 3.4)
		"raccourci":
			# The long way by the corner, the short one straight.
			for step in 5:
				pen.dot(Vector2(-9.5, 3.6 - step * 3.4), 1.1)
			for step in 4:
				pen.dot(Vector2(-6.4 + step * 3.4, -11.2), 1.1)
			pen.arrow(Vector2(-7, 6.5), Vector2(9.5, -8.5), 2.8)
			pen.dot(Vector2(-8, 7.6), 3.6)
		"uravi":
			pen.dot(Vector2(-0.5, -0.5), 10.8)
			pen.ribbon(Vector2(-0.5, -0.5), 10.8)
			pen.dot(Vector2(-4.6, -6.4), 1.7, TouchZone.CREAM)
		"doigt":
			pen.line([Vector2(-2.5, -5.2), Vector2(-2.5, 5)], 4.6)
			pen.line([Vector2(2.0, 1.2), Vector2(2.0, 6)], 4.2)
			pen.line([Vector2(6.0, 2.6), Vector2(6.0, 6)], 4.0)
			pen.fill([Vector2(-4.8, 3.0), Vector2(8.0, 3.0), Vector2(8.0, 7.5), Vector2(6.0, 11.5), Vector2(-2.6, 11.5), Vector2(-8.4, 4.6), Vector2(-7.0, 2.6)])
			pen.arc(Vector2(-2.5, -5.2), 6.2, 165, 375, 2.0)
		"chute":
			pen.land([Vector2(-20, -3), Vector2(-3, -3), Vector2(-3, 20), Vector2(-20, 20)])
			pen.dot(Vector2(4, 3.4), 3.8)
			for streak: Array in [[0.8, -3.6], [4.0, -4.0], [7.2, -3.6]]:
				pen.line([Vector2(streak[0], streak[1]), Vector2(streak[0], streak[1] - 5.6)], 1.7)
		"distance":
			# What it rolled, along a ruler.
			pen.land([Vector2(-20, 1.5), Vector2(20, 1.5), Vector2(20, 9.5), Vector2(-20, 9.5)])
			for step in 6:
				pen.line([Vector2(-10.5 + step * 3.6, 1.4), Vector2(-10.5 + step * 3.6, 5.6 if step % 2 == 0 else 3.6)], 1.3, medal)
			for step in 4:
				pen.dot(Vector2(-11.4 + step * 3.6, -3.4), 1.1)
			pen.dot(Vector2(6.4, -3.6), 4.6)
		"calendrier":
			pen.line([Vector2(-8, -6.5), Vector2(8, -6.5), Vector2(8, 8.5), Vector2(-8, 8.5), Vector2(-8, -6.5)], 2.4)
			pen.fill([Vector2(-8, -6.5), Vector2(8, -6.5), Vector2(8, -2.6), Vector2(-8, -2.6)])
			pen.line([Vector2(-4, -10), Vector2(-4, -6)], 2.4)
			pen.line([Vector2(4, -10), Vector2(4, -6)], 2.4)
			pen.dot(Vector2(-2.6, 3.0), 2.4)


class Pen:
	extends RefCounted

	const EDGE := 0.8  # the smooth line round a shape

	var on: TouchZone
	var middle := Vector2.ZERO
	var scale := 1.0

	func put(point: Vector2) -> Vector2:
		return middle + point * scale

	func dot(at: Vector2, radius: float, ink := TouchZone.NIGHT) -> void:
		on.draw_circle(put(at), radius * scale, ink, true, -1.0, true)

	func ring(at: Vector2, radius: float, width := STROKE) -> void:
		on.draw_circle(put(at), radius * scale, TouchZone.NIGHT, false, width * scale, true)

	func arc(at: Vector2, radius: float, from: float, to: float, width: float, ink := TouchZone.NIGHT) -> void:
		on.draw_arc(put(at), radius * scale, deg_to_rad(from), deg_to_rad(to), 32, ink, width * scale, true)

	func arrow(from: Vector2, to: Vector2, width := 2.4) -> void:
		var ahead := from.direction_to(to)
		var aside := ahead.orthogonal() * (2.4 + width)
		var neck := to - ahead * (3.4 + width)
		line([from, neck], width)
		fill([neck + aside, to, neck - aside])

	func star(at: Vector2, radius: float, ink: Color) -> void:
		var shape := PackedVector2Array()
		for i in 10:
			shape.append(put(at + Vector2.UP.rotated(i * PI / 5.0) * radius * (0.48 if i % 2 else 1.0)))
		on.draw_colored_polygon(shape, ink)

	## With round ends. One shape for each part: a line and its two discs do not have the same width on the screen.
	func line(points: Array, width := STROKE, ink := TouchZone.NIGHT) -> void:
		for i in points.size() - 1:
			var from: Vector2 = points[i]
			var ahead := from.direction_to(points[i + 1])
			var shape: Array = []
			for step in 18:
				var turned := ahead.rotated(PI / 2.0 + PI * (step % 9) / 8.0 + (0.0 if step < 9 else PI))
				shape.append((from if step < 9 else points[i + 1]) + turned * (width - EDGE) / 2.0)
			fill(shape, ink)

	func fill(points: Array, ink := TouchZone.NIGHT) -> void:
		var shape := PackedVector2Array()
		for point: Vector2 in points:
			shape.append(put(point))
		on.draw_colored_polygon(shape, ink)
		shape.append(shape[0])
		on.draw_polyline(shape, ink, EDGE * scale, true)

	## Ground that goes to the rim of the medal.
	func land(points: Array, ink := TouchZone.NIGHT) -> void:
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array(points), _get_rim()):
			fill(Array(piece), ink)

	## A line that stops at the rim.
	func edge(points: Array) -> void:
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(points), _get_rim()):
			line(Array(piece), 2.2)

	## From the bottom to the right, by a quarter of a turn.
	func get_bend(turning: Vector2, radius: float) -> Array:
		var points: Array = [Vector2(turning.x - radius, 20.0)]
		for i in 17:
			points.append(turning + Vector2.LEFT.rotated(i / 16.0 * PI / 2.0) * radius)
		return points + [Vector2(20.0, turning.y - radius)]

	## The band round the Uravi, as on the real one.
	func ribbon(at: Vector2, radius: float) -> void:
		var sides: Array = [[], []]
		for i in 25:
			var along := PI * i / 24.0
			for side in 2:
				var up := deg_to_rad(13.0 if side else -13.0)
				var tilt := deg_to_rad(24.0)
				var point := Vector2(cos(up) * cos(along), sin(up) * cos(tilt) + cos(up) * sin(along) * sin(tilt))
				sides[side].append(at + point.rotated(deg_to_rad(-35.0)) * radius * 0.88)
		sides[1].reverse()
		fill(sides[0] + sides[1], TouchZone.CREAM)

	func _get_rim() -> PackedVector2Array:
		var rim := PackedVector2Array()
		for i in 48:
			rim.append(-DRAWING_AT / DRAWING_SCALE + Vector2.from_angle(TAU * i / 48.0) * RIM)
		return rim
