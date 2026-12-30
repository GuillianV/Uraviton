# The thumb, for our pictures only: where it is, the number of its gesture, and where it goes. Number -1: the thumb alone.
extends TouchZone

const RADIUS := 25.0

var number := 0
var at := Vector2.ZERO
var goes_to := Vector2.INF


func _draw() -> void:
	if number == 0:
		return
	if goes_to != Vector2.INF:
		var way := (goes_to - at).normalized()
		var from := at + way * (RADIUS + 5.0)
		for pass_width: float in [11.0, 6.0]:
			var ink := CREAM if pass_width > 8.0 else NIGHT
			draw_line(from, goes_to - way * 12.0, ink, pass_width, true)
			var grow := 3.0 if pass_width > 8.0 else 0.0
			draw_colored_polygon(PackedVector2Array([goes_to + way * grow * 1.6, goes_to - way * (16.0 + grow) + way.orthogonal() * (11.0 + grow * 1.4), goes_to - way * (16.0 + grow) - way.orthogonal() * (11.0 + grow * 1.4)]), ink)
	# Alone, it lets the bead of the rail show through.
	draw_circle(at, RADIUS, Color(NIGHT, 0.78 if number > 0 else 0.16), true, -1.0, true)
	draw_circle(at, RADIUS, CREAM, false, 2.5, true)
	if number > 0:
		_write(str(number), at, 26, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
