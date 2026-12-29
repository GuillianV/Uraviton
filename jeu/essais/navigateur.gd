# The real game, plus one line for the page: window.etat, the state of the ball at each image. Only for navigateur.py.
extends Node3D

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera

var _touches := 0
var _travel := Vector2.ZERO
var _finger_places := {}
var _step_speeds: Array[String] = []  # one per physics step since the last image


func _ready() -> void:
	process_physics_priority = 1000  # after the ball
	# Without a graphics card, drawing gives 2 images per second: only the cases with a picture draw.
	get_viewport().disable_3d = not JavaScriptBridge.eval("location.search.includes('dessin')", true)


func _input(event: InputEvent) -> void:
	# Like bille.gd: event.relative is wrong with two fingers in a browser.
	if event is InputEventScreenTouch:
		if event.pressed:
			_finger_places[event.index] = event.position
		else:
			_finger_places.erase(event.index)
	elif event is InputEventScreenDrag:
		_touches += 1
		_travel += event.position - _finger_places.get(event.index, event.position)
		_finger_places[event.index] = event.position


func _physics_process(_delta: float) -> void:
	_step_speeds.append("%.4f" % Vector2(_ball.linear_velocity.x, _ball.linear_velocity.z).length())


func _process(_delta: float) -> void:
	var place := _ball.global_position
	var speed := _ball.linear_velocity
	JavaScriptBridge.eval("(window.etats = window.etats || []).push([performance.now(),%f,%f,%f,%f,%f,%f,%d,%f,%f,[%s]])" % [
		place.x, place.y, place.z, speed.x, speed.z, rad_to_deg(_camera.heading), _touches, _travel.x, _travel.y, ",".join(_step_speeds)], true)
	_step_speeds.clear()
