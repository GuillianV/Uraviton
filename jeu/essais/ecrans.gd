# The same gestures on several widths of screen, through real touches (Input.parse_input_event), on an endless flat floor. One JSON line per run.
# godot --headless --path jeu --fixed-fps 30 res://essais/ecrans.tscn -- images=30 sortie=/tmp/e.jsonl          regular images, faster than real time
# godot --headless --path jeu res://essais/ecrans.tscn -- rythme=17,17,50 sortie=/tmp/e.jsonl                   real time, images of these lengths in ms, in turn
# As a phone does: at each image, the game learns where the finger is now. For all the cases and the table: ecrans.py
extends Node3D

const FLOOR_SIZE_M := 1200.0
const TICKS_PER_S := 120.0
const STOPPED_MPS := 0.05
const RACE_M := 30.0
const LONGEST_RUN_S := 60.0
const SETTLE_S := 0.3
const REFERENCE_PX := 390.0
const HEIGHTS := {360: 640, 390: 844, 430: 932}
const PHASE_SPREAD_S := 1.0 / 30.0  # a finger lands anywhere between two images

## Each gesture: when it starts, how long it lasts, its travel in pixels of a screen 390 wide. 290 px in 0.12 s every 0.32 s: the user's, version 2.
var _cases := {
	"un geste": [[0.0, 0.2, Vector2(0, -290)]],
	"un petit geste": [[0.0, 0.2, Vector2(0, -80)]],
	"dix gestes": _repeat(10, 0.0, Vector2(0, -290)),
	"virage": _repeat(5, 0.0, Vector2(0, -290)) + _repeat(2, 5 * 0.32, Vector2(290, 0)),
	"demi-tour": _repeat(3, 0.0, Vector2(0, -290)) + _repeat(12, 3 * 0.32, Vector2(0, 290)),
}

var _fixed_fps := 0.0
var _rhythm_ms: Array[float] = []
var _widths: Array[int] = [360, 390, 430]
var _units := ["part", "pixels"]
var _phase_count := 4
var _only := ""
var _out: FileAccess

var _world: Node3D
var _ball: RigidBody3D
var _image := 0
var _clock_s := 0.0  # of the finger: real time, or the images already shown at a fixed rate
var _began_s := INF
var _gestures: Array = []
var _scale := 1.0
var _is_down := false
var _run := {}


func _ready() -> void:
	process_physics_priority = 1000  # after the ball
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"images": _fixed_fps = float(parts[1])
			"rythme": _rhythm_ms.assign(Array(parts[1].split(",")).map(func(ms: String) -> float: return float(ms)))
			"largeurs": _widths.assign(Array(parts[1].split(",")).map(func(px: String) -> int: return int(px)))
			"unites": _units = Array(parts[1].split(","))
			"phases": _phase_count = int(parts[1])
			"cas": _only = parts[1]
			"sortie": _out = FileAccess.open(parts[1], FileAccess.WRITE)
			_: push_error("inconnu : " + argument)
	_clock_s = 0.0 if _fixed_fps else Time.get_ticks_usec() / 1e6
	assert((_fixed_fps > 0.0) != (_rhythm_ms.size() > 0), "images= ou rythme=")
	for width in _widths:
		for unit: String in _units:
			for title: String in _cases:
				if _only and _only != title:
					continue
				for phase in _phase_count:
					await _play(title, width, unit, phase)
	get_tree().quit(0)


func _repeat(count: int, from_s: float, travel: Vector2) -> Array:
	return range(count).map(func(i: int) -> Array: return [from_s + i * 0.32, 0.12, travel])


func _play(title: String, width: int, unit: String, phase: int) -> void:
	get_window().size = Vector2i(width, HEIGHTS[width])
	_start_world()
	_scale = width / REFERENCE_PX if unit == "part" else 1.0
	_gestures = _cases[title].duplicate()
	var last: Array = _gestures[-1]
	_run = {"cas": title, "largeur": width, "unite": unit, "phase": phase, "vmax": 0.0, "v_fin": 0.0, "trajet": 0.0, "chrono": null, "pas": 0}
	_run.merge({"images": _fixed_fps, "rythme": _rhythm_ms})
	var last_end_s: float = last[0] + last[1]
	_began_s = _clock_s + SETTLE_S + PHASE_SPREAD_S * phase / _phase_count
	while _gestures or _get_speed() > STOPPED_MPS or _clock_s < _began_s + last_end_s + 0.5:
		await get_tree().process_frame
		if _clock_s > _began_s + LONGEST_RUN_S:
			_run.trop_long = true
			break
	_run.x = _ball.global_position.x
	_run.z = _ball.global_position.z
	_began_s = INF
	var line := JSON.stringify(_run)
	if _out:
		_out.store_line(line)
	else:
		print(line)


func _start_world() -> void:
	if _world:
		_world.free()
	_world = load("res://principal.tscn").instantiate()
	for child in _world.get_children():
		if child is not RigidBody3D and child is not Camera3D:
			child.free()
	_world.set_script(null)
	_ball = _world.get_node("Bille")
	_ball.position = Vector3(0, 0.5, 0)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(FLOOR_SIZE_M, 1, FLOOR_SIZE_M)
	collision.shape = shape
	body.add_child(collision)
	body.position.y = -0.5
	_world.add_child(body)
	add_child(_world)
	_is_down = false


## The end of the image: the finger is read just before the next one, as a browser does.
func _process(_delta: float) -> void:
	_image += 1
	if _rhythm_ms:
		OS.delay_usec(int(_rhythm_ms[_image % _rhythm_ms.size()] * 1000.0))
		_clock_s = Time.get_ticks_usec() / 1e6
	else:
		_clock_s = (_image + 1) / _fixed_fps
	_move_finger(_clock_s - _began_s)
	Input.flush_buffered_events()


func _move_finger(now_s: float) -> void:
	while _gestures and now_s >= _gestures[0][0]:
		var start_s: float = _gestures[0][0]
		var duration_s: float = _gestures[0][1]
		var travel: Vector2 = _gestures[0][2]
		var size := Vector2(get_window().size)
		var from := Vector2(0.5 * size.x, 0.5 * size.y) - travel * _scale / 2.0
		if not _is_down:
			_is_down = true
			_send_touch(from, true)
		var place := from + travel * _scale * minf((now_s - start_s) / duration_s, 1.0)
		var drag := InputEventScreenDrag.new()
		drag.position = place
		Input.parse_input_event(drag)
		if now_s < start_s + duration_s:
			return
		_send_touch(place, false)
		_is_down = false
		_gestures.pop_front()


func _send_touch(place: Vector2, is_pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = place
	touch.pressed = is_pressed
	Input.parse_input_event(touch)


func _physics_process(delta: float) -> void:
	if _began_s == INF or not _ball:
		return
	if _ball.since_finger_s == 0.0 and _run.pas == 0:
		_run.pas = 1
	elif _run.pas:
		_run.pas += 1
	var speed := _get_speed()
	_run.vmax = maxf(_run.vmax, speed)
	_run.trajet += speed * delta
	if _gestures or _run.pas and not _run.has("fin_pas"):
		_run.v_fin = speed
	if not _gestures and not _run.has("fin_pas"):
		_run.fin_pas = _run.pas
	if _run.chrono == null and _run.trajet >= RACE_M:
		_run.chrono = _run.pas / TICKS_PER_S
		_run.chrono_mur = _clock_s - _began_s


func _get_speed() -> float:
	return Vector2(_ball.linear_velocity.x, _ball.linear_velocity.z).length()
