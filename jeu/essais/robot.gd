# The robot player: swipes like a finger through Bille.push, and writes what happens as JSON lines.
# godot --headless --path jeu --fixed-fps 60 res://essais/robot.tscn -- graine=1 parties=50 sortie=/tmp/r.jsonl
# Everything counts physics steps, so a seed gives the same game at any number of images per second.
extends Node3D

const GAME := preload("res://principal.tscn")
const TICKS_PER_S := 120
const TICKS_PER_TOUCH := 2  # a phone gives about 60 touch positions per second

# The player. Why each value: docs/testeur/version1.md
const REACTION_TOUCHES := 15  # 0.25 s
const AIM_ERROR_DEG := 12.0
const LENGTH_ERROR := 0.2
const MISTAKE_PART := 0.03
const LONGEST_SWIPE_PX := 200.0
const SHORTEST_SWIPE_PX := 12.0
const REACHED_M := 1.5
const GIVE_UP_S := 15.0

## Places (x, z) of the test ground, and where one can go from each.
const PLACES := [
	Vector2(0, 15), Vector2(11.5, 10), Vector2(12, 7), Vector2(13, 1.5), Vector2(13, -11),
	Vector2(13, -16), Vector2(17, -16), Vector2(9, -16), Vector2(0, -15), Vector2(0, -11),
	Vector2(0, 2), Vector2(-11, 3), Vector2(-11, -13), Vector2(-14, -16), Vector2(-17, -13),
	Vector2(-17, 5), Vector2(-12, 13), Vector2(17, 15),
]
const WAYS := [
	[1, 10, 11, 16, 17], [0, 2, 17], [1, 3], [2, 4, 10], [3, 5], [4, 6, 7], [5], [5], [7, 9], [8, 10],
	[0, 3, 9, 11], [0, 10, 12, 15], [11, 13], [12, 14], [13, 15], [11, 14, 16], [0, 15], [0, 1],
]

var _seed := 1
var _game_count := 1
var _game_s := 60.0
var _is_wild := false
var _out: FileAccess

var _dice := RandomNumberGenerator.new()
var _game: Node3D
var _ball: RigidBody3D
var _camera: Camera3D
var _floors: Array[Dictionary] = []
var _walls: Array[Dictionary] = []

var _tick := 0
var _seen: Array[Dictionary] = []
var _goal := 0
var _came_from := 0
var _goal_since := 0
var _cruise_mps := 6.0
var _swipe: Array[Vector2] = []
var _rest_touches := 0
var _swipe_heading := 0.0

var _start := Vector3.ZERO
var _before := Vector3.ZERO
var _speeds: Array[float] = []
var _old_vy := 0.0
var _last_floor := {}
var _last_push_tick := -9999
var _back_tick := -9999
var _must_notice_return := false
var _off_ground_ticks := 0
var _backwards_ticks := 0
var _hidden_ticks := 0
var _still_from := Vector3.ZERO
var _still_tick := 0
var _still_px := 0.0
var _noted := {}
var _totals := {}


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"graine": _seed = int(parts[1])
			"parties": _game_count = int(parts[1])
			"duree": _game_s = float(parts[1])
			"fou": _is_wild = parts[1] == "1"
			"sortie": _out = FileAccess.open(parts[1], FileAccess.WRITE)
	_begin()


func _begin() -> void:
	_dice.seed = _seed
	_game = GAME.instantiate()
	add_child(_game)
	_ball = _game.get_node("Bille")
	_camera = _game.get_node("Camera")
	_floors = _get_boxes("Terrain/Sols")
	_walls = _get_boxes("Terrain/Murs") + _get_boxes("Terrain/Blocs")
	_start = _ball.global_position
	_before = _start
	_tick = 0
	_seen.clear()
	_speeds.clear()
	_old_vy = 0.0
	_swipe.clear()
	_rest_touches = 0
	_last_push_tick = -9999
	_back_tick = -9999
	_must_notice_return = false
	_off_ground_ticks = 0
	_backwards_ticks = 0
	_hidden_ticks = 0
	_still_from = _start
	_still_tick = 0
	_still_px = 0.0
	_noted = {}
	_totals = {"chutes": 0, "gestes": 0, "buts": 0, "abandons": 0, "envers_s": 0.0, "cache_s": 0.0}
	_cruise_mps = _dice.randf_range(4.0, 9.0)
	_came_from = 0
	_choose_goal(0)


func _get_boxes(path: String) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = []
	for shape: CollisionShape3D in _game.get_node(path).get_children():
		boxes.append({"name": String(shape.name), "from": shape.global_transform.affine_inverse(), "half": shape.shape.size / 2.0})
	return boxes


func _physics_process(_delta: float) -> void:
	if _tick >= _game_s * TICKS_PER_S:
		_end()
		return
	_watch()
	if _tick % TICKS_PER_TOUCH == 0:
		_look()
		if _is_wild:
			_play_wild()
		else:
			_play()
	_tick += 1


func _end() -> void:
	_totals["vitesse_voulue"] = _cruise_mps
	_note("partie", _totals, _ball.global_position)
	remove_child(_game)
	_game.free()
	_seed += 1
	_game_count -= 1
	if _game_count <= 0:
		if _out:
			_out.close()
		get_tree().quit(0)
		set_physics_process(false)
		return
	_begin()


# --- Playing

func _look() -> void:
	_seen.append({"place": _ball.global_position, "speed": _ball.linear_velocity, "heading": _camera.heading})
	if _seen.size() > REACTION_TOUCHES + 1:
		_seen.pop_front()


func _choose_goal(from: int) -> void:
	var ways: Array = WAYS[from].duplicate()
	if ways.size() > 1 and _dice.randf() > 0.15:
		ways.erase(_came_from)
	_came_from = from
	_goal = ways[_dice.randi_range(0, ways.size() - 1)]
	_goal_since = _tick


func _play() -> void:
	var seen: Dictionary = _seen[0]
	var place := Vector2(seen.place.x, seen.place.z)
	# It sees its return to the start, with the same delay as the rest.
	if _must_notice_return and _tick - _back_tick >= REACTION_TOUCHES * TICKS_PER_TOUCH:
		_must_notice_return = false
		_came_from = 0
		_choose_goal(0)
	if place.distance_to(PLACES[_goal]) < REACHED_M:
		_totals.buts += 1
		_choose_goal(_goal)
	elif _tick - _goal_since > GIVE_UP_S * TICKS_PER_S:
		_totals.abandons += 1
		_note("abandon", {"but": _goal}, _ball.global_position)
		_choose_goal(_came_from)

	if _swipe.is_empty():
		if _rest_touches > 0:
			_rest_touches -= 1
			return
		_prepare_swipe(seen, place)
	if not _swipe.is_empty():
		_push(_swipe.pop_front())
		if _swipe.is_empty():
			_rest_touches = _dice.randi_range(6, 20)  # the thumb lifts and comes back
			var turned := absf(rad_to_deg(angle_difference(_swipe_heading, _camera.heading)))
			if turned > 60.0 and _tick - _back_tick > TICKS_PER_S:
				_note("geste_tourne", {"degres": turned}, _ball.global_position)


func _prepare_swipe(seen: Dictionary, place: Vector2) -> void:
	var gap: Vector2 = PLACES[_goal] - place
	var wanted := gap.normalized() * minf(_cruise_mps, 1.5 + gap.length())
	var missing := wanted - Vector2(seen.speed.x, seen.speed.z)
	var travel: Vector2 = missing.rotated(seen.heading) / _ball.settings.push_mps_per_pixel
	travel = travel.rotated(deg_to_rad(_dice.randfn(0.0, AIM_ERROR_DEG))) * maxf(0.2, _dice.randfn(1.0, LENGTH_ERROR))
	if _dice.randf() < MISTAKE_PART:
		travel = Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(40.0, LONGEST_SWIPE_PX)
	travel = travel.limit_length(LONGEST_SWIPE_PX)
	if travel.length() < SHORTEST_SWIPE_PX:
		_rest_touches = 3
		return
	_fill_swipe(travel, _dice.randi_range(6, 16))  # 0.1 to 0.27 s


func _fill_swipe(travel: Vector2, touches: int) -> void:
	_totals.gestes += 1
	_swipe_heading = _camera.heading
	var done := 0.0
	for touch in touches:
		var part := (1.0 - cos(PI * (touch + 1) / touches)) / 2.0  # slow, fast, slow
		_swipe.append(travel * (part - done))
		done = part


## Not a player: huge swipes in any direction, to look for walls that let the ball through.
func _play_wild() -> void:
	if _swipe.is_empty():
		if _rest_touches > 0:
			_rest_touches -= 1
			return
		_fill_swipe(Vector2.from_angle(_dice.randf_range(-PI, PI)) * _dice.randf_range(200.0, 3000.0), _dice.randi_range(1, 10))
	_push(_swipe.pop_front())
	if _swipe.is_empty():
		_rest_touches = _dice.randi_range(0, 40)


func _push(travel: Vector2) -> void:
	_ball.push(travel)
	_last_push_tick = _tick
	_still_px += travel.length()


# --- Watching

func _watch() -> void:
	var place := _ball.global_position
	var speed := _ball.linear_velocity
	var flat_mps := Vector2(speed.x, speed.z).length()

	if place.distance_to(_before) > 1.0:
		_totals.chutes += 1
		_note("chute", {"bord": _last_floor.get("name", "?"), "bx": _last_floor.get("x", 0.0), "bz": _last_floor.get("z", 0.0),
			"bv": _last_floor.get("v", 0.0), "profondeur": _before.y, "duree": (_tick - int(_last_floor.get("tick", 0))) / float(TICKS_PER_S),
			"depuis_retour": (_tick - _back_tick) / float(TICKS_PER_S), "doigt_pose": not _swipe.is_empty()}, _before)
		if place.distance_to(_start) > 0.2:
			_note_once("saut_de_place", {}, place)
		_back_tick = _tick
		_must_notice_return = true
		_speeds.clear()
		_off_ground_ticks = 0
		_still_from = place
		_still_tick = _tick
		_still_px = 0.0
	if _back_tick >= 0 and _tick - _back_tick == TICKS_PER_S:
		_note("retour", {"ecart_1s": place.distance_to(_start), "vitesse_1s": flat_mps}, place)

	_watch_ground(place, flat_mps)
	_watch_walls(place)
	_watch_alone(place, speed, flat_mps)
	_watch_stuck(place)
	_watch_camera(place, speed, flat_mps)
	if _tick % 60 == 0:
		_note("ici", {"v": flat_mps, "cap": rad_to_deg(_camera.heading)}, place)
	_before = place
	_old_vy = speed.y


func _is_over(box: Dictionary, place: Vector3) -> bool:
	var inside: Vector3 = box.from * place
	return absf(inside.x) < box.half.x and absf(inside.z) < box.half.z


func _is_inside(box: Dictionary, place: Vector3) -> bool:
	return _is_over(box, place) and absf((box.from * place).y) < box.half.y


func _watch_ground(place: Vector3, flat_mps: float) -> void:
	for box in _floors:
		if _is_inside(box, place):
			_note_once("dans_le_sol", {"quoi": box.name}, place)
		if _is_over(box, place) and (box.from * place).y > 0.0:
			_last_floor = {"name": box.name, "x": place.x, "z": place.z, "v": flat_mps, "tick": _tick}
			_off_ground_ticks = 0
			return
	_off_ground_ticks += 1
	if _off_ground_ticks == 3 * TICKS_PER_S:
		_note("hors_du_sol_3s", {}, place)
	if place.y < _start.y - _ball.settings.fall_depth_m - 0.5:
		_note_once("trop_bas", {}, place)


func _watch_walls(place: Vector3) -> void:
	for box in _walls:
		if _is_inside(box, place):
			_note_once("dans_un_mur", {"quoi": box.name}, place)
		elif _is_over(box, place) and place.y > 0.0:
			_note_once("sur_un_mur", {"quoi": box.name}, place)


func _watch_alone(place: Vector3, speed: Vector3, flat_mps: float) -> void:
	_speeds.append(flat_mps)
	if _speeds.size() <= 12:
		return
	var old: float = _speeds.pop_front()
	var is_flat := absf(place.y - 0.5) < 0.05 or absf(place.y - 2.2633) < 0.05
	var on_ramp := absf(place.x) < 3.6 and place.z < 0.8 and place.z > -10.8
	if _tick - _last_push_tick > 14 and is_flat and not on_ramp and flat_mps - old > 0.3:
		_note_once("repart_seule", {"avant": old, "apres": flat_mps}, place)
	# A landing also throws the ball up: there it was going down just before.
	if speed.y > 1.0 and absf(_old_vy) < 0.5 and is_flat and not on_ramp and not _is_near_wall(place):
		_note_once("saute_seule", {"vy": speed.y, "v": flat_mps}, place)


func _is_near_wall(place: Vector3) -> bool:
	for box in _walls:
		var inside: Vector3 = box.from * place
		if absf(inside.x) < box.half.x + 0.7 and absf(inside.z) < box.half.z + 0.7:
			return true
	return false


## Stuck: the finger gave a lot, and the ball stays within 0.5 m for 4 s.
func _watch_stuck(place: Vector3) -> void:
	if place.distance_to(_still_from) > 0.5:
		_still_from = place
		_still_tick = _tick
		_still_px = 0.0
	elif _tick - _still_tick > 4 * TICKS_PER_S and _still_px > 300.0:
		_note("coincee", {"pixels": _still_px}, place)
		_still_tick = _tick
		_still_px = 0.0


func _watch_camera(place: Vector3, speed: Vector3, flat_mps: float) -> void:
	var eye := _camera.global_position
	for box in _floors + _walls:
		if _is_inside(box, eye):
			_note_once("camera_dans_un_mur", {"quoi": box.name}, eye)
	if _tick % 4 == 0:
		var ray := PhysicsRayQueryParameters3D.create(eye, place)
		ray.exclude = [_ball.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			_hidden_ticks = 0
		else:
			_hidden_ticks += 4
			_totals.cache_s += 4.0 / TICKS_PER_S
			if _hidden_ticks == 60:
				_note("bille_cachee", {}, place)
	var ahead := Vector2(-sin(_camera.heading), -cos(_camera.heading))
	if flat_mps > 1.5 and absf(rad_to_deg(ahead.angle_to(Vector2(speed.x, speed.z)))) > 120.0:
		_backwards_ticks += 1
		_totals.envers_s += 1.0 / TICKS_PER_S
	else:
		if _backwards_ticks > 2 * TICKS_PER_S:
			_note("a_l_envers", {"duree": _backwards_ticks / float(TICKS_PER_S)}, place)
		_backwards_ticks = 0


# --- Writing

## At most one line of a kind each second, so that a long fault does not fill the file.
func _note_once(kind: String, details: Dictionary, place: Vector3) -> void:
	if _tick - int(_noted.get(kind, -9999)) >= TICKS_PER_S:
		_note(kind, details, place)
	_noted[kind] = _tick


func _note(kind: String, details: Dictionary, place: Vector3) -> void:
	var line := {"graine": _seed, "quoi_arrive": kind, "t": snappedf(_tick / float(TICKS_PER_S), 0.01),
		"x": snappedf(place.x, 0.01), "y": snappedf(place.y, 0.01), "z": snappedf(place.z, 0.01)}
	line.merge(details)
	if _out:
		_out.store_line(JSON.stringify(line))
	elif kind != "ici":
		print(JSON.stringify(line))
