# Tells the page around the game what happens, and records the play: fingers, ball and camera, so that the team can see it again.
# Journal.note("chute", {"niveau": 1, "x": 3.2, "y": -5.0, "z": 12.0})
# The ball is the node of the group « bille », or else the first RigidBody3D of the scene.
# Replay, see outils/rejeu.py: godot ... -- --rejeu=/tmp/partie.json
extends Node

const KINDS := ["pret", "debut", "chute", "reussite", "abandon", "images", "trace", "reglages"]
const FPS_PERIOD_S := 10.0
const POSE_PERIOD_S := 0.1
const SEND_PERIOD_S := 1.0
const JUMP_M := 5.0  # further than this between two poses: the ball was put back somewhere
const LAST_PRIORITY := 1000  # after the scripts of the ball and of the camera
const FINGER_POINT_COUNT := 12

var _clock_s := 0.0
var _next_fps_s := FPS_PERIOD_S
var _next_pose_s := 0.0
var _next_send_s := SEND_PERIOD_S
var _poses: Array[float] = []  # t, ball x y z, camera x y z, camera quaternion x y z w
var _gestures: Array[float] = []  # t, kind (0 slide, 1 press, 2 release), finger, x, y, slide x, slide y
var _replay := {}
var _finger: Line2D


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_priority = LAST_PRIORITY
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--rejeu="):
			_start_replay(argument.trim_prefix("--rejeu="))
	note("pret")


func _process(delta: float) -> void:
	_clock_s += delta
	if _replay:
		_play_recorded()
		return
	if _clock_s >= _next_pose_s:
		_next_pose_s = _clock_s + POSE_PERIOD_S
		_record_pose()
	if _clock_s >= _next_send_s:
		_next_send_s = _clock_s + SEND_PERIOD_S
		_send_trace()
	if _clock_s >= _next_fps_s:
		_next_fps_s = _clock_s + FPS_PERIOD_S
		note("images", {"par_seconde": Engine.get_frames_per_second()})


func _input(event: InputEvent) -> void:
	if _replay:
		return
	if event is InputEventScreenDrag:
		_add_gesture(0, event.index, event.position, event.relative)
	elif event is InputEventScreenTouch:
		_add_gesture(1 if event.pressed else 2, event.index, event.position, Vector2.ZERO)


## details : niveau, x, y, z, duree, par_seconde. Des nombres seulement, le reste est refusé par le site.
func note(kind: String, details: Dictionary = {}) -> void:
	assert(kind in KINDS)
	var line := {"kind": kind, "t": snappedf(_clock_s, 0.01)}
	line.merge(details)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.parent.postMessage({uraviton: %s}, window.location.origin)" % JSON.stringify(line), true)
	elif kind != "trace":
		print("JOURNAL ", JSON.stringify(line))


## The player keeps these settings: the page opens the opinion, and both leave together. {"push_mps_per_pixel": 0.05, ...}, numbers only.
func send_settings(values: Dictionary) -> void:
	note("reglages", {"valeurs": values})


func _find_ball() -> RigidBody3D:
	var marked := get_tree().get_first_node_in_group("bille") as RigidBody3D
	if marked or not get_tree().current_scene:
		return marked
	return get_tree().current_scene.find_children("*", "RigidBody3D", true, false).pop_front()


func _add_gesture(kind: int, finger: int, position: Vector2, slide: Vector2) -> void:
	_gestures.append_array([snappedf(_clock_s, 0.001), kind, finger, snappedf(position.x, 0.1), snappedf(position.y, 0.1), snappedf(slide.x, 0.1), snappedf(slide.y, 0.1)])


func _record_pose() -> void:
	var ball := _find_ball()
	var camera := get_viewport().get_camera_3d()
	if not ball or not camera:
		return
	var turn := camera.global_basis.get_rotation_quaternion()
	for value: float in [_clock_s, ball.global_position.x, ball.global_position.y, ball.global_position.z,
			camera.global_position.x, camera.global_position.y, camera.global_position.z, turn.x, turn.y, turn.z, turn.w]:
		_poses.append(snappedf(value, 0.001))


func _send_trace() -> void:
	if _poses or _gestures:
		var size := get_viewport().get_visible_rect().size
		note("trace", {"largeur": roundf(size.x), "hauteur": roundf(size.y), "poses": _poses, "gestes": _gestures})
		_poses.clear()
		_gestures.clear()


func _start_replay(path: String) -> void:
	_replay = JSON.parse_string(FileAccess.get_file_as_string(path))
	RenderingServer.render_loop_enabled = false  # until the wanted moment
	_finger = Line2D.new()
	_finger.width = 14.0
	_finger.default_color = Color(1, 1, 1, 0.7)
	_finger.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_finger.end_cap_mode = Line2D.LINE_CAP_ROUND
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.add_child(_finger)
	add_child(layer)


## The recorded fingers go through the menus and the rules, the recorded ball and camera correct what drifts.
func _play_recorded() -> void:
	if _clock_s >= _replay.de:
		RenderingServer.render_loop_enabled = true
	while _replay.gestes and _replay.gestes[0][0] <= _clock_s:
		_replay_gesture(_replay.gestes.pop_front())
	while _replay.poses.size() > 1 and _replay.poses[1][0] <= _clock_s:
		_replay.poses.pop_front()
	var ball := _find_ball()
	var camera := get_viewport().get_camera_3d()
	if not ball or not camera or not _replay.poses or _replay.poses[0][0] > _clock_s:
		return
	var before: Array = _replay.poses[0]
	var after: Array = _replay.poses[mini(1, _replay.poses.size() - 1)]
	var ratio := clampf(inverse_lerp(before[0], after[0], _clock_s), 0.0, 1.0) if after[0] > before[0] else 0.0
	if _get_vector(before, 1).distance_to(_get_vector(after, 1)) > JUMP_M:
		ratio = 0.0
	for node: Node3D in [ball, camera]:
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ball.global_position = _get_vector(before, 1).lerp(_get_vector(after, 1), ratio)
	camera.global_position = _get_vector(before, 4).lerp(_get_vector(after, 4), ratio)
	camera.global_basis = Basis(_get_turn(before).slerp(_get_turn(after), ratio))


func _get_vector(pose: Array, first: int) -> Vector3:
	return Vector3(pose[first], pose[first + 1], pose[first + 2])


func _get_turn(pose: Array) -> Quaternion:
	return Quaternion(pose[7], pose[8], pose[9], pose[10]).normalized()


func _replay_gesture(gesture: Array) -> void:
	var to_window := get_viewport().get_final_transform()
	var position := Vector2(gesture[3], gesture[4])
	if gesture[1] == 0:
		var drag := InputEventScreenDrag.new()
		drag.index = int(gesture[2])
		drag.position = to_window * position
		drag.relative = to_window.basis_xform(Vector2(gesture[5], gesture[6]))
		Input.parse_input_event(drag)
	else:
		var touch := InputEventScreenTouch.new()
		touch.index = int(gesture[2])
		touch.position = to_window * position
		touch.pressed = gesture[1] == 1
		Input.parse_input_event(touch)
	if gesture[1] == 2:
		_finger.clear_points()
	else:
		_finger.add_point(position)
		if _finger.get_point_count() > FINGER_POINT_COUNT:
			_finger.remove_point(0)
