# The finish as in a game: a path over the void, the ball rolling to the line, the time, the result. Prints what it checks.
# Arguments: vue=route (default) | loin | large | etroit | haut (seen from a path 3 m higher) ; temps=119.9 fixes the time shown.
extends Node3D

const FAR_M := 40.0
const PATH_WIDTHS := {"route": 10.0, "loin": 10.0, "large": 12.0, "etroit": 8.0, "haut": 10.0}

var _time_s := 0.0
var _is_done := false
var _fixed_s := -1.0
var _speed := 10.0

@onready var _ball: MeshInstance3D = $Bille


func _ready() -> void:
	var view := "route"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("vue="):
			view = argument.trim_prefix("vue=")
		if argument.begins_with("temps="):
			_fixed_s = argument.trim_prefix("temps=").to_float()
	var finish: Node3D = load("res://art/arrivee.tscn").instantiate()
	finish.name = "Arrivee"
	finish.passage_m = PATH_WIDTHS[view]
	add_child(finish)
	var width: float = finish.passage_m
	_add_box("herbe", Vector3(width - 0.8, 1.0, 60.0 + finish.court_m), Vector3(0, -0.5, 30.0 - finish.court_m / 2.0))
	for side: float in [-1.0, 1.0]:
		_add_box("quartz", Vector3(0.4, 1.0, 60.0 + finish.court_m), Vector3(side * (width / 2 - 0.2), -0.5, 30.0 - finish.court_m / 2.0))
	_ball.position = Vector3(0, 0.5, FAR_M)
	if view in ["loin", "haut"]:
		_speed = 0.0
	if view == "haut":
		_ball.position.y += 3.0
		_add_box("herbe", Vector3(width, 1.0, 40.0), Vector3(0, 2.5, FAR_M + 10.0))
	$Resultat.restart_pressed.connect(func() -> void: print("SIGNAL recommencer"))
	print("textes : ", [0.0, 2.3, 9.99, 59.96, 60.0, 119.9, 600.0].map(TimeDigits.write))


func _process(delta: float) -> void:
	_time_s += delta
	if _is_done:
		_speed = move_toward(_speed, 0.0, 9.0 * delta)
	$EcranJeu.show_time(_fixed_s if _fixed_s >= 0.0 else _time_s)
	_ball.position.z -= _speed * delta
	_ball.rotate(Vector3.LEFT, _speed * delta / 0.5)
	if _ball.position.z < 0.0 and not _is_done:
		_is_done = true
		$Arrivee.celebrate()
		$Resultat.show_result(_fixed_s if _fixed_s >= 0.0 else _time_s)
		$EcranJeu.hide()
		$Panneau.hide()
		print("arrivée à ", _time_s)
	$Camera.position = _ball.position + Vector3(0, 4.7, 7)


func _add_box(material_name: String, size: Vector3, place: Vector3) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.mesh.size = size
	box.material_override = load("res://art/matieres/%s.tres" % material_name)
	box.position = place
	add_child(box)
