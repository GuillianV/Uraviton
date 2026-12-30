# The finger of the tests of the island. It has no scene: it is not a test.
extends "res://tests/essai.gd"


func _wait(duration_s: float) -> void:
	for i in ceili(duration_s * 60.0):
		await get_tree().process_frame


func _touch(at: Vector2, is_pressed: bool, is_canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = is_pressed
	event.canceled = is_canceled
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
	await get_tree().process_frame


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = at
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
	await get_tree().process_frame


func _tap(at: Vector2) -> void:
	await _touch(at, true)
	await _touch(at, false)
