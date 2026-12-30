# A zone where the finger slides: it tells where the finger comes down, where it goes and when it leaves. Places are from its own corner. tapped comes just before let_go.
class_name SlideZone
extends TouchZone

signal pressed(place: Vector2)
signal slid(place: Vector2)
signal let_go(is_canceled: bool)

var is_down := false


func _input(event: InputEvent) -> void:
	super(event)
	if is_down and _finger == -1:
		is_down = false
		let_go.emit(event.canceled)


func _follow(place: Vector2) -> void:
	if is_down:
		slid.emit(place)
	else:
		is_down = true
		pressed.emit(place)
