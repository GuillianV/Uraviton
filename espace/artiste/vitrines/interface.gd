# The buttons and the panel over the real game, with a finger that opens, slides, drives, resets, closes. Prints each signal.
# regarder.py copies it into its copy of the game: it is not in the published game. Looked at 0.5, 1.4, 2.4 and 3.6 s.
extends Node3D

const SETTINGS := [
	{"name": "a", "label": "Accélération", "min": 0.01, "max": 0.12, "step": 0.005, "value": 0.035},
	{"name": "b", "label": "Vitesse maximum", "min": 6.0, "max": 20.0, "step": 0.5, "value": 12.0},
	{"name": "c", "label": "Poids", "min": 0.2, "max": 2.0, "step": 0.1, "value": 1.0},
	{"name": "d", "label": "Maniabilité", "min": 1.0, "max": 3.0, "step": 0.1, "value": 1.5},
	{"name": "e", "label": "Freinage", "min": 0.0, "max": 100.0, "step": 1.0, "value": 31.0},
	{"name": "f", "label": "Rebond", "min": 0.0, "max": 100.0, "step": 1.0, "value": 26.0},
]

@onready var _ball: RigidBody3D = $Principal/Bille


func _ready() -> void:
	var height := get_viewport().get_visible_rect().size.y
	$Panneau.show_settings(SETTINGS)
	$Panneau.setting_changed.connect(func(which: String, value: float) -> void: print("SIGNAL réglage ", which, " ", value))
	$Panneau.reset_pressed.connect(func() -> void:
		print("SIGNAL remettre")
		$Panneau.show_settings(SETTINGS))
	$Panneau.send_pressed.connect(func() -> void: print("SIGNAL envoyer"))
	$EcranJeu.restart_pressed.connect(func() -> void: print("SIGNAL recommencer"))
	await _slide(0, Vector2(200, 450), Vector2(38, 38), 0.1)
	print("un geste de conduite fini sur un bouton : panneau ouvert ? ", $Panneau/Plaque.visible)
	_ball.go_to(Vector3(0, 0.5, 15))
	await _wait(0.7)
	await _tap(Vector2(38, 38))
	await _slide(0, Vector2(60, height - 160), Vector2(120, height - 160), 0.3)
	print("vitesse de la bille après le panneau : ", snappedf(_ball.linear_velocity.length(), 0.01))
	_slide(1, Vector2(300, height - 115), Vector2(360, height - 115), 0.8)
	await _slide(0, Vector2(200, 450), Vector2(200, 380), 0.3)
	print("vitesse, un doigt sur le panneau et un sur la bille : ", snappedf(_ball.linear_velocity.length(), 0.01))
	await _wait(0.9)
	await _tap(Vector2(300, height - 25))
	await _tap(Vector2(60, height - 25))
	await _tap(Vector2(290, 38))
	await _wait(0.1)
	print("son coupé ? ", AudioServer.is_bus_mute(0))
	await _tap(Vector2(352, 38))
	await _tap(Vector2(38, 38))
	await _wait(0.1)
	print("panneau ouvert ? ", $Panneau/Plaque.visible)


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout


func _tap(place: Vector2) -> void:
	await _slide(0, place, place, 0.08)


func _slide(finger: int, from: Vector2, to: Vector2, duration_s: float) -> void:
	_touch(finger, from, true)
	for step in 6:
		await _wait(duration_s / 6.0)
		var drag := InputEventScreenDrag.new()
		drag.index = finger
		drag.position = from.lerp(to, (step + 1) / 6.0)
		_send(drag)
	_touch(finger, to, false)


func _touch(finger: int, place: Vector2, is_pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = place
	touch.pressed = is_pressed
	_send(touch)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
