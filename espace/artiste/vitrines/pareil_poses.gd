# The same as pareil.gd at the thirteen places of a real game (poses.json), ball and camera as they were.
# cases=16: the things grouped by squares of 16 m: more of them are far, and so drawn by their simpler models. The hardest test for these.
extends "res://vitrines/pareil.gd"

const CASES := preload("res://vitrines/cases.gd")

var _poses: Array = JSON.parse_string(FileAccess.get_file_as_string("res://vitrines/poses.json"))


func _ready() -> void:
	_names = range(_poses.size()).map(func(i: int) -> String: return "pose_%02d" % i)
	super()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("cases="):
			CASES.cut(_game, argument.trim_prefix("cases=").to_float())
	var camera: Camera3D = _game.get_node("Camera")
	camera.set_physics_process(false)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _show(name_: String) -> void:
	var p: Array = _poses[name_.trim_prefix("pose_").to_int()]
	_game.get_node("Bille").go_to(Vector3(p[1], p[2], p[3]))
	_game.get_node("Camera").global_transform = Transform3D(Basis(Quaternion(p[7], p[8], p[9], p[10]).normalized()), Vector3(p[4], p[5], p[6]))

