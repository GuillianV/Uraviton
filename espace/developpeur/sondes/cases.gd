# The real game at the thirteen recorded places of cases_poses.json, one PNG each. Run by cases.py on copies of the game.
# The clock counts pictures: wind and water are the same in every copy. pour=FOLDER
extends Node3D

const FIRST := 20  # pictures before the first place
const WAIT := 6  # between two places

var _game: Node3D
var _poses: Array = JSON.parse_string(FileAccess.get_file_as_string("res://cases_poses.json"))
var _folder := OS.get_cmdline_user_args()[0].trim_prefix("pour=")


func _ready() -> void:
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = "res://niveaux/tutoriel.json"
	add_child(_game)
	_game.set_physics_process(false)
	_game.get_node("Bille").freeze = true
	_game.get_node("Camera").set_physics_process(false)


func _process(_delta: float) -> void:
	var picture := Engine.get_process_frames() - FIRST
	get_viewport().disable_3d = picture < 0 or picture % WAIT < WAIT - 2  # long at the size of a phone: only just before a PNG
	if picture < 0 or picture % WAIT:
		return
	var i := picture / WAIT
	if i > 0:
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_folder, i])
	if i == _poses.size():
		get_tree().quit()
		return
	var pose: Array = _poses[i]
	_game.get_node("Bille").go_to(Vector3(pose[1], pose[2], pose[3]))
	var camera: Camera3D = _game.get_node("Camera")
	camera.global_transform = Transform3D(Basis(Quaternion(pose[7], pose[8], pose[9], pose[10]).normalized()), Vector3(pose[4], pose[5], pose[6]))
	camera.reset_physics_interpolation()
