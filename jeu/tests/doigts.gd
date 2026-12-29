# Two fingers: the ball obeys the travel of each finger, even when the browser gives a false event.relative.
extends Node3D

const LEFT := Vector2(100, 700)
const RIGHT := Vector2(290, 600)
const STEP_PX := Vector2(0, -45)
const SAME_MPS := 0.001

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera

var _places := {}
var _failures := PackedStringArray()


func _ready() -> void:
	get_window().size = Vector2i(390, 844)  # without a screen, 64 wide
	var start := _ball.global_position
	var alone := await _play(start, func() -> void:
		_touch(0, LEFT, true)
		await _slide(0, 6))
	_check(alone.z < -0.5, "un doigt pousse la bille")

	var brushed := await _play(start, func() -> void:
		_touch(0, LEFT, true)
		await _slide(0, 3)
		_touch(1, RIGHT, true)
		await _slide(0, 3)
		_touch(1, RIGHT, false))
	_check(brushed.distance_to(alone) < SAME_MPS, "un doigt posé sans bouger ne change rien : %s au lieu de %s" % [brushed, alone])

	var relayed := await _play(start, func() -> void:
		_touch(0, LEFT, true)
		await _slide(0, 3)
		_touch(1, RIGHT, true)
		_touch(0, _places[0], false)
		await _slide(1, 3))
	_check(relayed.distance_to(alone) < SAME_MPS, "deux pouces qui se relaient poussent comme un seul : %s au lieu de %s" % [relayed, alone])

	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


## The speed of the ball after the gesture.
func _play(start: Vector3, gesture: Callable) -> Vector3:
	_ball.go_to(start)
	_camera.place_behind(0.0)
	for step in 60:
		await get_tree().physics_frame
	await gesture.call()
	for step in 60:  # a heavy ball still receives the push
		await get_tree().physics_frame
	var speed := _ball.linear_velocity
	print("MESURE vitesse après le geste : ", speed)
	for finger: int in _places.keys():
		_touch(finger, _places[finger], false)
	return speed


func _touch(finger: int, place: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = place
	event.pressed = is_pressed
	if is_pressed:
		_places[finger] = place
	else:
		_places.erase(finger)
	_send(event)


## As Godot does in a browser: the relative travel is counted from the last finger that did anything.
func _slide(finger: int, steps: int) -> void:
	for step in steps:
		var event := InputEventScreenDrag.new()
		event.index = finger
		event.position = _places[finger] + STEP_PX
		event.relative = event.position - (RIGHT if step == 0 and _places.size() == 2 else _places[finger])
		_places[finger] = event.position
		_send(event)
		await get_tree().process_frame
		await get_tree().physics_frame


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))


func _check(is_true: bool, rule: String) -> void:
	if not is_true:
		_failures.append(rule)
