# The real game, plus one line for the page: window.etat, the state of the ball at each image. Only for navigateur.py.
extends Node3D

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera

var _touches := 0
var _travel := Vector2.ZERO


func _ready() -> void:
	# Without a graphics card, drawing gives 2 images per second: only the cases with a picture draw.
	get_viewport().disable_3d = not JavaScriptBridge.eval("location.search.includes('dessin')", true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_touches += 1
		_travel += event.relative


func _process(_delta: float) -> void:
	var place := _ball.global_position
	var speed := _ball.linear_velocity
	JavaScriptBridge.eval("(window.etats = window.etats || []).push([performance.now(),%f,%f,%f,%f,%f,%f,%d,%f,%f])" % [
		place.x, place.y, place.z, speed.x, speed.z, rad_to_deg(_camera.heading), _touches, _travel.x, _travel.y], true)
