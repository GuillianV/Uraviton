# On every phone size: the game fills the page, and a gesture of the same length in pixels of the phone gives the same speed, whatever the density.
extends Node3D

const SIZES: Array[Vector2i] = [Vector2i(360, 640), Vector2i(390, 700), Vector2i(390, 760), Vector2i(390, 844), Vector2i(430, 932)]  # in pixels of the phone
const DENSITIES: Array[float] = [1.0, 3.0]
const GESTURE_PX := 290.0
const GESTURE_STEPS := 12
const LARGEST_GAP := 1.001

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera


func _ready() -> void:
	var start := _ball.global_position
	var failures := PackedStringArray()
	var speeds: Array[float] = []
	var ball_parts: Array[float] = []
	for density in DENSITIES:
		for page: Vector2 in SIZES:
			var size := Vector2i(page * density)
			get_window().size = size
			_ball.screen_density = density
			_ball.go_to(start)
			_camera.place_behind(0.0)
			for step in 60:
				await get_tree().physics_frame
			var to_window := get_window().get_final_transform()
			var filled := to_window * get_viewport().get_visible_rect()
			if filled.position.length() > 1.0 or (filled.size - Vector2(size)).length() > 1.5:
				failures.append("%s : le jeu remplit la page, il prend %s" % [size, filled])
			var place := to_window * _camera.unproject_position(_ball.global_position)
			var side := to_window * _camera.unproject_position(_ball.global_position + Vector3(0.5, 0, 0))
			ball_parts.append((side.x - place.x) * 2.0 / size.x)
			await _swipe(-GESTURE_PX * density)
			speeds.append(_ball.linear_velocity.length())
			print("MESURE %d x %d, densité %d : vitesse %.3f m/s, bille large de %.1f %% de l'écran, à %.0f %% de la hauteur" % [page.x, page.y, density, speeds[-1], ball_parts[-1] * 100.0, place.y / size.y * 100.0])
	if speeds.min() < 1.0 or speeds.max() / speeds.min() > LARGEST_GAP:
		failures.append("le même geste en pixels du téléphone donne la même vitesse")
	if ball_parts.max() / ball_parts.min() > 1.01:
		failures.append("la bille garde sa taille à l'écran")
	for failure in failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if failures else 0)


## In pixels of the window, as the phone gives them.
func _swipe(travel_px: float) -> void:
	var from := Vector2(get_window().size) / 2.0
	var touch := InputEventScreenTouch.new()
	touch.position = from
	touch.pressed = true
	Input.parse_input_event(touch)
	for step in GESTURE_STEPS:
		var event := InputEventScreenDrag.new()
		event.position = from + Vector2(0.0, travel_px * (step + 1) / GESTURE_STEPS)
		event.relative = Vector2(0.0, travel_px / GESTURE_STEPS)
		Input.parse_input_event(event)
		await get_tree().process_frame
	for step in 60:  # a heavy ball still receives the push
		await get_tree().physics_frame
