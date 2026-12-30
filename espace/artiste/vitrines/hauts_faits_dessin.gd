# What is written over the pictures of the trees: names, and what a medal and a bud are.
extends TouchZone

var view := ""
var camera: Camera3D
var home: Node3D


func _draw() -> void:
	match view:
		"ile":
			_name("Grand arbre", camera.unproject_position(home.get_foot("ile") + Vector3(0, 3.35, 0)))
			_name("Petit arbre", camera.unproject_position(home.get_foot("ilot1") + Vector3(0, 2.45, 0)) + Vector2(31, 0))
			_name("Petit arbre", camera.unproject_position(home.get_foot("ilot2") + Vector3(0, 2.45, 0)) + Vector2(31, 0))
		"pres":
			_point_at("Gagné", home.hung_at.ile[5], Vector2(215, 548))
			_point_at("Pas encore gagné", home.hung_at.ile[11], Vector2(120, 480))


func _name(text: String, foot: Vector2) -> void:
	var left := foot + Vector2(-_measure(text, 18) / 2.0, 0.0)
	draw_string_outline(FONT, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 7, NIGHT)
	draw_string(FONT, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)


## A cream label, and a line to the thing.
func _point_at(text: String, thing: Vector3, middle: Vector2) -> void:
	var end := camera.unproject_position(thing)
	var box := Vector2(_measure(text, 20) + 32.0, 42.0)
	end = end.move_toward(middle, 23.0)
	draw_line(middle, end, NIGHT, 6.0, true)
	draw_line(middle, end, CREAM, 3.0, true)
	_draw_plate(Rect2(middle - box / 2.0, box), CREAM, 21.0, NIGHT)
	_write(text, middle, 20, NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
