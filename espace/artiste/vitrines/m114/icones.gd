# The thirteen drawings of the feats, one for each kind of exploit, dark on a yellow medal, with the tick of what is won. Drawn for a radius of 16, then scaled.
class_name FeatIcons
extends RefCounted

const RADIUS := 16.0
const STROKE := 2.7
const GREEN := Color("1f8a3b")
const TICK_AT := Vector2(11.0, 10.5)
const TICK_RADIUS := 7.2
const DRAWING_AT := Vector2(-1.6, -1.6)  # the drawing makes room for the tick
const DRAWING_SCALE := 0.88
## In the order of the rows inside a level.
const KINDS := {
	"time": ["level_1", "level_2", "level_3", "level_4", "any_6", "any_7"],
	"finish": ["level_10", "any_1", "any_2", "any_3", "any_4", "any_5", "any_8"],
	"without": ["level_5", "level_6", "level_8", "level_9", "level_11", "level_23"],
	"finger": ["level_7"],
	"jump": ["level_12", "level_13", "level_14", "any_9", "any_10"],
	"through": ["level_15", "level_16", "level_17", "level_18"],
	"top": ["level_19", "level_20", "level_21", "level_22"],
	"pin": ["level_25", "level_26", "level_27", "any_11"],
	"bell": ["level_28"],
	"around": ["level_24"],
	"fall": ["any_12"],
	"roll": ["level_29", "any_13"],
	"calendar": ["any_14"],
}


static func find_kind(feat: String) -> String:
	for kind: String in KINDS:
		if feat in KINDS[kind]:
			return kind
	push_error("no drawing for " + feat)
	return ""


static func draw(on: TouchZone, feat: String, middle: Vector2, radius: float, medal := TouchZone.YELLOW, paper := TouchZone.CREAM) -> void:
	draw_medal(on, find_kind(feat), middle, radius, medal, paper)


## paper: what is behind the medal, it cuts the tick out.
static func draw_medal(on: TouchZone, kind: String, middle: Vector2, radius: float, medal := TouchZone.YELLOW, paper := TouchZone.CREAM) -> void:
	var share := radius / RADIUS
	on.draw_circle(middle, radius, medal, true, -1.0, true)
	draw_kind(on, kind, middle + DRAWING_AT * share, radius * DRAWING_SCALE, medal)
	var at := middle + TICK_AT * share
	on.draw_circle(at, (TICK_RADIUS + 1.7) * share, paper, true, -1.0, true)
	on.draw_circle(at, TICK_RADIUS * share, GREEN, true, -1.0, true)
	var pen := Pen.new()
	pen.on = on
	pen.middle = at
	pen.scale = share
	pen.line([Vector2(-3.4, 0.3), Vector2(-1.0, 2.8), Vector2(3.5, -2.5)], 2.3, Color.WHITE)


static func draw_kind(on: TouchZone, kind: String, middle: Vector2, radius: float, medal := TouchZone.YELLOW) -> void:
	var pen := Pen.new()
	pen.on = on
	pen.middle = middle
	pen.scale = radius / RADIUS
	match kind:
		"time":
			pen.ring(Vector2(0, 1.5), 7.8)
			pen.line([Vector2(0, -7), Vector2(0, -10)])
			pen.line([Vector2(-3, -10.6), Vector2(3, -10.6)])
			pen.line([Vector2(0, 1.5), Vector2(3.2, -2.2)])
		"finish":
			pen.line([Vector2(-6, -10), Vector2(-6, 10.5)])
			pen.fill([Vector2(-6, -10), Vector2(-2, -10.8), Vector2(2, -9), Vector2(8.5, -9.8), Vector2(8.5, 0.6), Vector2(2, 1.4), Vector2(-2, -0.4), Vector2(-6, 0.4)])
		"without":
			pen.ring(Vector2.ZERO, 8.6)
			pen.line([Vector2(-6, -6), Vector2(6, 6)])
		"finger":
			pen.line([Vector2(-2.5, -8.2), Vector2(-2.5, 4)], 4.6)
			pen.line([Vector2(2.0, 0.2), Vector2(2.0, 5)], 4.2)
			pen.line([Vector2(6.0, 1.6), Vector2(6.0, 5)], 4.0)
			pen.fill([Vector2(-4.8, 2.0), Vector2(8.0, 2.0), Vector2(8.0, 6.5), Vector2(6.0, 10.5), Vector2(-2.6, 10.5), Vector2(-8.4, 3.6), Vector2(-7.0, 1.6)])
		"jump":
			pen.fill([Vector2(-11.5, 5), Vector2(-4.8, 5), Vector2(-4.8, 9.5), Vector2(-9.5, 9.5)])
			pen.fill([Vector2(4.8, 5), Vector2(11.5, 5), Vector2(9.5, 9.5), Vector2(4.8, 9.5)])
			pen.arc(Vector2(0, 3), 8.2, 188, 318, 2.3)
			pen.fill([Vector2(3.0, -2.0), Vector2(10.6, -4.2), Vector2(8.6, 3.2)])
			pen.dot(Vector2(-7.6, 0.8), 3.4)
		"through":
			pen.arc(Vector2(0, -1), 8.2, 180, 360, 3.4)
			pen.line([Vector2(-8.2, -1), Vector2(-8.2, 9)], 3.4)
			pen.line([Vector2(8.2, -1), Vector2(8.2, 9)], 3.4)
			pen.line([Vector2(0, 10), Vector2(0, 2)])
			pen.fill([Vector2(-4.2, 3), Vector2(4.2, 3), Vector2(0, -3)])
		"top":
			pen.fill([Vector2(-12, 9), Vector2(-6.4, 1.6), Vector2(-4.4, 3.2), Vector2(0.4, -3.6), Vector2(4.2, -3.6), Vector2(7.4, 2.4), Vector2(8.8, 1.8), Vector2(12, 9)])
			pen.dot(Vector2(2.3, -7.8), 3.6)
		"pin":
			pen.turn = deg_to_rad(20)
			pen.fill([Vector2(-1.6, -4.6), Vector2(1.6, -4.6), Vector2(2.2, -1.4), Vector2(4.4, 2.6), Vector2(4.5, 5.6), Vector2(2.8, 10.6), Vector2(-2.8, 10.6), Vector2(-4.5, 5.6), Vector2(-4.4, 2.6), Vector2(-2.2, -1.4)])
			pen.dot(Vector2(0, -7.4), 3.3)
			pen.line([Vector2(-1.9, -3.2), Vector2(1.9, -3.2)], 1.6, medal)
		"bell":
			pen.fill([Vector2(-9.2, 6.2), Vector2(-6.6, 2.8), Vector2(-6.2, -2.6), Vector2(-4.2, -6.6), Vector2(0, -8.4), Vector2(4.2, -6.6), Vector2(6.2, -2.6), Vector2(6.6, 2.8), Vector2(9.2, 6.2)])
			pen.dot(Vector2(0, -9.2), 1.9)
			pen.dot(Vector2(0, 8.8), 2.4)
		"around":
			# A ball that goes round a post: the way passes behind it, then in front.
			var way := []
			for i in 25:
				var angle := deg_to_rad(-62.0 + 304.0 * i / 24.0)
				way.append(Vector2(11.0 * cos(angle), 3.0 + 5.0 * sin(angle)))
			pen.line([Vector2(0, -10), Vector2(0, 3.5)], 5.0)
			pen.line(way, 5.2, medal)
			pen.line(way, 2.4)
			pen.dot(Vector2(-7.6, 6.8), 4.0)  # left: the tick is on the right
		"fall":
			pen.fill([Vector2(-12, -2), Vector2(-3, -2), Vector2(-3, 9), Vector2(-7.5, 9)])
			pen.dot(Vector2(-6.4, -6.2), 3.5)
			pen.arc(Vector2(-1, 0.5), 6.6, 278, 360, 2.4)
			pen.line([Vector2(5.6, 0), Vector2(5.6, 4)], 2.4)
			pen.fill([Vector2(1.4, 4), Vector2(9.8, 4), Vector2(5.6, 10)])
		"roll":
			pen.dot(Vector2(4.2, -0.6), 6.0)
			pen.line([Vector2(-11, 8), Vector2(11, 8)], 2.4)
			pen.line([Vector2(-10.5, -4.4), Vector2(-4.6, -4.4)], 2.3)
			pen.line([Vector2(-12, -0.4), Vector2(-5.4, -0.4)], 2.3)
			pen.line([Vector2(-9.5, 3.6), Vector2(-4.6, 3.6)], 2.3)
		"calendar":
			pen.line([Vector2(-8, -6.5), Vector2(8, -6.5), Vector2(8, 8.5), Vector2(-8, 8.5), Vector2(-8, -6.5)], 2.4)
			pen.fill([Vector2(-8, -6.5), Vector2(8, -6.5), Vector2(8, -2.6), Vector2(-8, -2.6)])
			pen.line([Vector2(-4, -10), Vector2(-4, -6)], 2.4)
			pen.line([Vector2(4, -10), Vector2(4, -6)], 2.4)
			pen.dot(Vector2(2.6, 3.4), 2.4)


class Pen:
	extends RefCounted

	var on: TouchZone
	var middle := Vector2.ZERO
	var scale := 1.0
	var turn := 0.0

	func put(point: Vector2) -> Vector2:
		return middle + point.rotated(turn) * scale

	func dot(at: Vector2, radius: float) -> void:
		on.draw_circle(put(at), radius * scale, TouchZone.NIGHT, true, -1.0, true)

	func ring(at: Vector2, radius: float) -> void:
		on.draw_circle(put(at), radius * scale, TouchZone.NIGHT, false, STROKE * scale, true)

	func arc(at: Vector2, radius: float, from: float, to: float, width: float) -> void:
		on.draw_arc(put(at), radius * scale, deg_to_rad(from), deg_to_rad(to), 32, TouchZone.NIGHT, width * scale, true)

	## With round ends.
	func line(points: Array, width := STROKE, ink := TouchZone.NIGHT) -> void:
		var path := PackedVector2Array()
		for point: Vector2 in points:
			path.append(put(point))
			on.draw_circle(put(point), width * scale / 2.0, ink, true, -1.0, true)
		on.draw_polyline(path, ink, width * scale, true)

	func fill(points: Array) -> void:
		var shape := PackedVector2Array()
		for point: Vector2 in points:
			shape.append(put(point))
		on.draw_colored_polygon(shape, TouchZone.NIGHT)
		shape.append(shape[0])
		on.draw_polyline(shape, TouchZone.NIGHT, 1.0 * scale, true)
