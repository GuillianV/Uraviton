# The robot player: a simulated thumb (joueur.gd) pushes through Bille.push, and what happens is written as JSON lines.
# godot --headless --path jeu --fixed-fps 60 res://essais/robot.tscn -- graine=1 parties=50 joueur=habitue sortie=/tmp/r.jsonl
# Any value of the thumb or of the ball can be tried: ... aim_deg=8 push_mps_per_pixel=0.05
# On a level: niveau=res://niveaux/x.json passe=raccourci. For all the numbers and the map at once: mesurer.py
# On another scene: scene=res://x.tscn chemin=/tmp/chemin.json, a list of points [[x, y, z], ...] from the start to the finish.
# Everything counts physics steps, so a seed gives the same game at any number of images per second.
extends Node3D

const Thumb := preload("res://essais/joueur.gd")
const Flights := preload("res://essais/vols.gd")
const TICKS_PER_S := 120
const TICKS_PER_TOUCH := 2  # a phone gives about 60 touch positions per second
const GIVE_UP_S := 20.0  # no progress on the path: a player would start again
const REACHED_M := 1.5
const PENNED_S := 8.0
const PENNED_M := 3.0
const MAST_NEAR_M := 10.0  # going away from nearer than this without a touch is a missed mast
const MAST_AWAY_M := 1.5
const LOST_DEG := 100.0  # the camera looks further than this from the path: the player no longer sees where to go
const FOUND_DEG := 60.0
const LOST_TURN_DEG := 45.0  # and it is the camera that turned away, in one second, not the path that bends
const LOST_AHEAD_M := 6.0

## Places (x, z) of the test ground, and where one can go from each. 18 and 19: jumps down from the plateau, as the user does.
const PLACES := [
	Vector2(0, 15), Vector2(11.5, 10), Vector2(12, 7), Vector2(13, 3), Vector2(13, -13),
	Vector2(13, -16), Vector2(17, -16), Vector2(9, -16), Vector2(0, -15), Vector2(0, -11),
	Vector2(0, 4), Vector2(-11, 4), Vector2(-11, -13), Vector2(-14, -16), Vector2(-17, -13),
	Vector2(-17, 5), Vector2(-12, 13), Vector2(17, 15), Vector2(-4, -14), Vector2(4, -14),
]
const WAYS := [
	[1, 10, 11, 16, 17], [0, 2, 17], [1, 3], [2, 4, 10], [3, 5], [4, 6, 7], [5], [5], [9, 18, 19], [8, 10, 18, 19],
	[0, 3, 9, 11], [0, 10, 12, 15], [11, 13], [12, 14], [13, 15], [11, 14, 16], [0, 15], [0, 1], [12], [7],
]

var _seed := 1
var _game_count := 1
var _game_s := 60.0
var _is_wild := false
var _player_name := "habitue"
var _scene := "res://principal.tscn"
var _path: Array[Vector3] = []  # empty: wanders on the test ground
var _level_path := ""
var _through := ""  # the road of the level to take, empty: the main one
var _level: Level
var _places := {}  # slice of the level -> the passage it belongs to
var _passage := ""  # the last one whose floor was under the ball
var _hole := ""  # the hole crossed since
var _flights: Flights
var _touched := {}  # the passages rolled on since the last return
var _writes_trace := false
var _changes := {}  # other values of the thumb (joueur.gd) or of the ball (conduite.tres), for this run only
var _out: FileAccess

var _dice := RandomNumberGenerator.new()
var _game: Node3D
var _old_world: World3D
var _ball: RigidBody3D
var _camera: Camera3D
var _floors: Array[Dictionary] = []
var _walls: Array[Dictionary] = []

var _tick := 0
var _thumb: Thumb
var _goal := 0
var _came_from := 0
var _was_down := false
var _down_heading := 0.0
var _swipe: Array[Vector2] = []
var _rest_touches := 0
var _is_over := false

var _trace := {}
var _penned_from := Vector3.ZERO
var _penned_tick := 0
var _penned_ways := {}
var _penned_px := 0.0

var _start := Vector3.ZERO
var _before := Vector3.ZERO
var _speeds: Array[float] = []
var _dues: Array[float] = []
var _old_vy := 0.0
var _is_flat := false
var _last_floor := {}
var _last_push_tick := -9999
var _last_wall_tick := -9999
var _back_tick := -9999
var _must_notice_return := false
var _off_ground_ticks := 0
var _backwards_ticks := 0
var _hidden_ticks := 0
var _looks: Array[float] = []  # where the camera looked, 10 times per second, for one second
var _is_lost := false
var _still_from := Vector3.ZERO
var _still_tick := 0
var _still_px := 0.0
var _mast_nearest := {}  # of this pass: distance, side, height, speed. Empty: the ball is not coming to the mast
var _mast_farthest_m := 0.0  # since the last miss
var _miss_tick := -9999
var _must_notice_miss := false
var _has_changed_way := false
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
			"joueur": _player_name = parts[1]
			"scene": _scene = parts[1]
			"niveau": _level_path = parts[1]
			"passe": _through = parts[1]
			"trace": _writes_trace = parts[1] == "1"
			"chemin":
				for point: Array in JSON.parse_string(FileAccess.get_file_as_string(parts[1])):
					_path.append(Vector3(point[0], point[1], point[2]))
			"sortie": _out = FileAccess.open(parts[1], FileAccess.WRITE)
			_: _changes[parts[0]] = float(parts[1])


## A new physics world each time: otherwise a game depends, by tiny amounts that grow, on the games played before it.
func _begin() -> void:
	_old_world = get_tree().root.find_world_3d()  # kept until the next game: the engine still looks at it for one image
	get_tree().root.world_3d = World3D.new()
	_dice.seed = _seed
	_game = load(_scene).instantiate()
	if _level_path:
		_game.level_path = _level_path
	add_child(_game)
	_level = _game.get("level")
	if _level_path and not _level:
		push_error("le niveau ne s'ouvre pas : " + _level_path)
		get_tree().quit(1)
		set_physics_process(false)
		return
	_ball = get_tree().get_first_node_in_group("bille")
	_camera = _ball.camera
	_ball.wall_hit.connect(func(_place: Vector3, _normal: Vector3, _lost: float) -> void: _last_wall_tick = _tick)
	if _level:
		_read_level()
		_flights = Flights.new(_level, get_tree().root.find_world_3d().direct_space_state, _ball)
	_floors = _get_boxes("Terrain/Sols")
	_walls = _get_boxes("Terrain/Murs") + _get_boxes("Terrain/Blocs")
	_start = _ball.global_position
	_before = _start
	_tick = 0
	_is_over = false
	_has_changed_way = false
	_was_down = false
	_trace = {"session": "%s%d" % [_player_name, _seed], "kind": "trace", "largeur": 390, "hauteur": 700, "poses": [], "gestes": []}
	_forget_pen(_start)
	_speeds.clear()
	_dues.clear()
	_old_vy = 0.0
	_last_floor = {}
	_swipe.clear()
	_rest_touches = 0
	_last_push_tick = -9999
	_last_wall_tick = -9999
	_back_tick = -9999
	_must_notice_return = false
	_off_ground_ticks = 0
	_backwards_ticks = 0
	_hidden_ticks = 0
	_looks.clear()
	_is_lost = false
	_still_from = _start
	_still_tick = 0
	_still_px = 0.0
	_forget_mast()
	_noted = {}
	_totals = {"chutes": 0, "mats_manques": 0, "gestes": 0, "buts": 0, "abandons": 0, "envers_s": 0.0, "cache_s": 0.0}
	_thumb = Thumb.new()
	_thumb.setup(_player_name, _dice, _ball)
	for key: String in _changes:
		if key in _thumb.profile:
			_thumb.profile[key] = _changes[key]
		elif key in _ball.settings:
			_ball.settings.set(key, _changes[key])
		else:
			push_error("réglage inconnu : " + key)
	if _path:
		_thumb.set_path(_path.duplicate(), _level != null)
	else:
		_wander_from(0)


func _read_level() -> void:
	_places.clear()
	_passage = ""
	_hole = ""
	_touched.clear()
	for road in _level.roads:
		for slice in road.slices:
			var name_of: String = slice.point.nom if slice.point.nom else "point %d" % slice.point.number
			_places[slice] = name_of if road == _level.roads[0] else "%s / %s" % [road.name, name_of]
	if _path:
		return
	_path = _level.get_points(_through)
	if _through and _level.roads.all(func(road: LevelRoad) -> bool: return road.name != _through):
		push_error("chemin inconnu : " + _through)
		get_tree().quit(1)
	# For the map
	var roads := []
	for road in _level.roads:
		var quads := []
		for i in road.slices.size() - 1:
			if road.slices[i].has_floor:
				var quad := []
				for corner: Vector3 in [road.slices[i].get_corner(-1.0), road.slices[i].get_corner(1.0), road.slices[i + 1].get_corner(1.0), road.slices[i + 1].get_corner(-1.0)]:
					quad.append([snappedf(corner.x, 0.01), snappedf(corner.z, 0.01)])
				quads.append(quad)
		var points := []
		for point in road.points:
			var place := road.get_place(point.at_m)
			var right := road.slices[road.find_slice(point.at_m)].right
			var slice := road.slices[road.find_slice(point.at_m)]
			points.append({"passage": _places[slice], "metre": snappedf(point.at_m, 0.1), "x": place.x, "z": place.z, "rx": right.x, "rz": right.z, "demi": slice.half_m, "role": point.role})
		roads.append({"nom": road.name, "sol": quads, "points": points})
	_note("niveau", {"chemins": roads, "trajet": _path.map(func(p: Vector3) -> Array: return [snappedf(p.x, 0.01), snappedf(p.z, 0.01)])}, _ball.global_position)


## Which passage is under the ball, for the falls: a hole counts when the ball was over it after the last floor.
func _watch_passage(place: Vector3, is_on_floor: bool) -> void:
	var slice := _level._find_nearest(place)
	if not slice.has_floor:
		_hole = _places[slice]
		_touched[_hole] = true
	elif is_on_floor:
		_passage = _places[slice]
		_hole = ""
		_touched[_passage] = true


func _note_flight(flight: Dictionary) -> void:
	if flight:
		_note("vol", flight, _ball.global_position)


func _forget_mast() -> void:
	_mast_nearest = {}
	_mast_farthest_m = 0.0
	_must_notice_miss = false


## A missed mast: the ball came near it, in any direction, and goes away without a touch. The next one counts once it has come back a little.
func _watch_mast(place: Vector3, flat_mps: float) -> void:
	var gap: Vector3 = place - _level.finish.place
	var away_m := Vector2(gap.x, gap.z).length()
	if _mast_nearest.is_empty():
		_mast_farthest_m = maxf(_mast_farthest_m, away_m)
		if away_m < MAST_NEAR_M and away_m < _mast_farthest_m - MAST_AWAY_M:
			_mast_nearest = {"distance": INF}
	if _mast_nearest.is_empty():
		return
	if away_m < _mast_nearest.distance:
		_mast_nearest = {"distance": away_m, "cote": gap.dot(_level.finish.way.cross(Vector3.UP)), "haut": gap.y, "v": flat_mps, "px": place.x, "pz": place.z}
	elif away_m > _mast_nearest.distance + MAST_AWAY_M:
		_totals.mats_manques += 1
		_note("mat_manque", _mast_nearest, place)
		_mast_nearest = {}
		_mast_farthest_m = away_m
		_miss_tick = _tick
		_must_notice_miss = true


func _get_boxes(path: String) -> Array[Dictionary]:
	var boxes: Array[Dictionary] = []
	if not _game.has_node(path):
		return boxes
	for shape: CollisionShape3D in _game.get_node(path).get_children():
		boxes.append({"name": String(shape.name), "from": shape.global_transform.affine_inverse(), "half": shape.shape.size / 2.0})
	return boxes


func _physics_process(_delta: float) -> void:
	if _game == null:
		_begin()
		return
	if _is_over or _tick >= _game_s * TICKS_PER_S:
		_end()
		return
	_watch()
	# At each step, as the rules of the game do: a fast ball only brushes the mast for one or two of them.
	if _level and _level.is_finished(_ball.global_position):
		var flight := _flights.stop(_tick / float(TICKS_PER_S), _ball.global_position)  # it touches the mast in the air
		if flight:
			flight.tombe = false
			flight.au_mat = true
			_note_flight(flight)
		_note("arrivee", {"duree": _tick / float(TICKS_PER_S), "mats_manques": _totals.mats_manques}, _ball.global_position)
		_is_over = true
		return
	if _tick % TICKS_PER_TOUCH == 0:
		if _is_wild:
			_play_wild()
		else:
			_play()
	if _writes_trace and _tick % 12 == 0:
		_record_pose()
	_tick += 1


func _end() -> void:
	_totals["duree"] = _tick / float(TICKS_PER_S)
	if _writes_trace:
		_out.store_line(JSON.stringify(_trace))
	if _level:
		_note("vie", {"passages": _touched.keys(), "chute_a": ""}, _ball.global_position)
	_note("partie", _totals, _ball.global_position)
	remove_child(_game)
	_game.free()
	_game = null
	_seed += 1
	_game_count -= 1
	if _game_count <= 0:
		if _out:
			_out.close()
		get_tree().quit(0)
		set_physics_process(false)


# --- Playing

func _wander_from(from: int) -> void:
	_came_from = from
	_goal = from
	var points: Array[Vector3] = [_ball.global_position]
	_thumb.set_path(points)
	for _step in 3:
		_add_goal()


func _add_goal() -> void:
	var ways: Array = WAYS[_goal].duplicate()
	if ways.size() > 1 and _dice.randf() > 0.15:
		ways.erase(_came_from)
	_came_from = _goal
	_goal = ways[_dice.randi_range(0, ways.size() - 1)]
	var place: Vector2 = PLACES[_goal]
	# The user does not leave the plateau always at the same place.
	if _goal >= 18:
		place.y = _dice.randf_range(-17.5, -11.5)
	_thumb.add_point(Vector3(place.x, 0.5, place.y))


func _play() -> void:
	# It sees its return to the start, with the same delay as the rest.
	if _must_notice_return and _tick - _back_tick >= _thumb.profile.reaction_s * TICKS_PER_S:
		_must_notice_return = false
		if _path:
			_thumb.find_leg_again()
		else:
			_wander_from(0)
	# And the mast that it missed.
	if _must_notice_miss and _tick - _miss_tick >= _thumb.profile.reaction_s * TICKS_PER_S:
		_must_notice_miss = false
		_thumb.come_back_to_end()
	# It wanted the shortcut and slid to the main road: it takes that one, as a player would.
	if _through and not _has_changed_way and _thumb.is_panicking and _thumb.is_walled_off():
		_has_changed_way = true
		_thumb.change_path(_level.get_points(""))
		_note("change_de_voie", {}, _ball.global_position)
	if _path:
		if not _level and _thumb.get_last_leg() and _thumb.get_distance_to_end() < REACHED_M:
			_note("arrivee", {"duree": _tick / float(TICKS_PER_S)}, _ball.global_position)
			_is_over = true
			return
	elif _thumb.get_legs_left() < 3:
		_totals.buts += 1
		_add_goal()
	if _thumb.get_stuck_s() > GIVE_UP_S:
		_totals.abandons += 1
		_note("abandon", {}, _ball.global_position)
		_is_over = true
		return

	var travel := _thumb.play()
	if travel != Vector2.ZERO and not _was_down:
		_totals.gestes += 1
		_down_heading = _camera.heading
		_record_gesture(1, _thumb.finger - travel, Vector2.ZERO)
		_was_down = true
	if travel != Vector2.ZERO:
		_push(travel)
		_record_gesture(0, _thumb.finger, travel)
	if _was_down and not _thumb.is_down:
		_was_down = false
		_record_gesture(2, _thumb.finger, Vector2.ZERO)
		var turned := absf(rad_to_deg(angle_difference(_down_heading, _camera.heading)))
		if turned > 60.0 and _tick - _back_tick > TICKS_PER_S:
			_note("geste_tourne", {"degres": turned}, _ball.global_position)


func _fill_swipe(travel: Vector2, touches: int) -> void:
	_totals.gestes += 1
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
	_penned_px += travel.length()
	_penned_ways[posmod(roundi(travel.rotated(-_camera.get_push_heading()).angle() / (PI / 4.0)), 8)] = true


# --- Watching

func _watch() -> void:
	var place := _ball.global_position
	var speed := _ball.linear_velocity
	var flat_mps := Vector2(speed.x, speed.z).length()

	if place.distance_to(_before) > 1.0:
		_totals.chutes += 1
		if _level:
			_note_flight(_flights.stop(_tick / float(TICKS_PER_S), _before))
		_note("chute", {"bord": _last_floor.get("name", "?"), "bx": _last_floor.get("x", 0.0), "bz": _last_floor.get("z", 0.0),
			"bv": _last_floor.get("v", 0.0), "profondeur": _before.y, "duree": (_tick - int(_last_floor.get("tick", 0))) / float(TICKS_PER_S),
			"depuis_retour": (_tick - _back_tick) / float(TICKS_PER_S), "doigt_pose": _thumb.is_down or not _swipe.is_empty()}, _before)
		if _level:
			var lost_at := _hole if _hole else _passage
			_touched[lost_at] = true
			_note("vie", {"passages": _touched.keys(), "chute_a": lost_at, "bx": _last_floor.get("x", 0.0), "bz": _last_floor.get("z", 0.0)}, _before)
			_touched.clear()
			_hole = ""
			_forget_mast()
			_thumb.remember_fall(Vector2(_last_floor.get("x", 0.0), _last_floor.get("z", 0.0)))
		if place.distance_to(_game._back_place if _level else _start) > 0.2:
			_note_once("saut_de_place", {}, place)
		_back_tick = _tick
		_must_notice_return = true
		_speeds.clear()
		_dues.clear()
		_off_ground_ticks = 0
		_still_from = place
		_still_tick = _tick
		_still_px = 0.0
		_forget_pen(place)
	if _back_tick >= 0 and _tick - _back_tick == TICKS_PER_S:
		_note("retour", {"ecart_1s": place.distance_to(_game._back_place if _level else _start), "vitesse_1s": flat_mps}, place)

	_watch_ground(place, flat_mps)
	_watch_walls(place)
	_watch_alone(place, speed, flat_mps)
	_watch_stuck(place)
	_watch_pen(place)
	_watch_camera(place, speed, flat_mps)
	if _level:
		_watch_u_turn(place, flat_mps)
		_watch_mast(place, flat_mps)
		_note_flight(_flights.look(_tick / float(TICKS_PER_S), place, flat_mps))
	if _tick % 60 == 0:
		_note("ici", {"v": flat_mps, "cap": rad_to_deg(_camera.heading)}, place)
	_before = place
	_old_vy = speed.y


func _is_above(box: Dictionary, place: Vector3) -> bool:
	var inside: Vector3 = box.from * place
	return absf(inside.x) < box.half.x and absf(inside.z) < box.half.z


func _is_inside(box: Dictionary, place: Vector3) -> bool:
	return _is_above(box, place) and absf((box.from * place).y) < box.half.y


func _watch_ground(place: Vector3, flat_mps: float) -> void:
	for box in _floors:
		if _is_inside(box, place):
			_note_once("dans_le_sol", {"quoi": box.name}, place)
	var ray := PhysicsRayQueryParameters3D.create(place, place + Vector3.DOWN * 4.0, 1, [_ball.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	_is_flat = not hit.is_empty() and hit.normal.y > 0.9999 and absf(place.y - hit.position.y - 0.5) < 0.05
	if _level:
		_watch_passage(place, not hit.is_empty() and place.y - hit.position.y < 0.8)
	if hit:
		var body: CollisionObject3D = hit.collider
		var shape: Node = body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
		_last_floor = {"name": String(shape.name), "x": place.x, "z": place.z, "v": flat_mps, "tick": _tick}
		_off_ground_ticks = 0
		return
	_off_ground_ticks += 1
	if _off_ground_ticks == 3 * TICKS_PER_S:
		_note("hors_du_sol_3s", {}, place)
	# A level says itself how deep one can fall at each place: half a metre more, and the ball should have come back.
	if _level.is_fallen(place + Vector3.UP * 0.5) if _level else place.y < _start.y - _ball.settings.fall_depth_m - 0.5:
		_note_once("trop_bas", {}, place)


func _watch_walls(place: Vector3) -> void:
	for box in _walls:
		if _is_inside(box, place):
			_note_once("dans_un_mur", {"quoi": box.name}, place)
		elif _is_above(box, place) and place.y > 0.0:
			_note_once("sur_un_mur", {"quoi": box.name}, place)


## A heavy ball takes a push little by little: the speed that it is still to receive from the finger. 0 in version 1.
func _get_due_mps() -> float:
	if not "_coming_push" in _ball:
		return 0.0
	return _ball._coming_push.length() * maxf(1.0, _ball.settings.turn_strength)


func _watch_alone(place: Vector3, speed: Vector3, flat_mps: float) -> void:
	_speeds.append(flat_mps)
	_dues.append(_get_due_mps())
	if _is_near_wall(place):
		_last_wall_tick = _tick  # a bounce gives speed back
	if _speeds.size() <= 12:
		return
	var old: float = _speeds.pop_front()
	var given: float = maxf(0.0, _dues.pop_front() - _get_due_mps())  # by the finger, during these 12 steps
	var is_flat := _is_flat if _level else absf(place.y - 0.5) < 0.05 or absf(place.y - 2.2633) < 0.05
	var on_ramp := not _level and absf(place.x) < 3.6 and place.z < 0.8 and place.z > -10.8
	if _tick - _last_push_tick > 14 and is_flat and not on_ramp and flat_mps - old > 0.3 + given and _tick - _last_wall_tick > 18:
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


func _forget_pen(place: Vector3) -> void:
	_penned_from = place
	_penned_tick = _tick
	_penned_ways = {}
	_penned_px = 0.0


## Penned: pushed in at least 5 of 8 ways, the ball stays in the same corner. enfermee.tscn then says if it is really closed.
func _watch_pen(place: Vector3) -> void:
	if place.distance_to(_penned_from) > PENNED_M:
		_forget_pen(place)
	elif _tick - _penned_tick > PENNED_S * TICKS_PER_S and _penned_ways.size() >= 5 and _penned_px > 1000.0:
		_note("enfermee", {"pixels": _penned_px, "directions": _penned_ways.size()}, place)
		_is_over = true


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


## A U-turn that nobody asked for: the thumb wants to go along the path, and the camera turns to look back.
func _watch_u_turn(place: Vector3, flat_mps: float) -> void:
	if _tick - _back_tick < TICKS_PER_S or _thumb.is_panicking or _thumb.is_coming_back or _thumb.get_distance_to_end() < LOST_AHEAD_M:
		_looks.clear()
		_is_lost = false
		return
	if _tick % 12:
		return
	_looks.append(_camera.heading)
	if _looks.size() > 11:
		_looks.pop_front()
	var gap := _get_lost_deg(_camera.heading)
	var least := gap
	for look in _looks:
		least = minf(least, _get_lost_deg(look))
	if _is_lost:
		_is_lost = gap > FOUND_DEG
	elif gap > LOST_DEG and gap - least > LOST_TURN_DEG:
		_is_lost = true
		_note("demi_tour", {"degres": gap, "tourne": gap - least, "v": flat_mps, "mur_depuis": (_tick - _last_wall_tick) / float(TICKS_PER_S)}, place)


## How far this look is from the path: the part under the ball or the part ahead, the nearer one. In a sharp corner the two differ, and either is a good look.
func _get_lost_deg(look: float) -> float:
	var least := 180.0
	for ahead: float in [0.0, LOST_AHEAD_M]:
		var way := _thumb._get_ahead(ahead + 1.0) - _thumb._get_ahead(ahead)
		least = minf(least, absf(rad_to_deg(angle_difference(look, atan2(-way.x, -way.y)))))
	return least


# --- Writing

## The same lines as jeu/journal writes on the phone, so that comparer.py measures the robot and the user alike.
func _record_pose() -> void:
	var turn := _camera.global_basis.get_rotation_quaternion()
	var ball := _ball.global_position
	var eye := _camera.global_position
	for value: float in [_tick / float(TICKS_PER_S), ball.x, ball.y, ball.z, eye.x, eye.y, eye.z, turn.x, turn.y, turn.z, turn.w]:
		_trace.poses.append(snappedf(value, 0.001))


func _record_gesture(kind: int, place: Vector2, slide: Vector2) -> void:
	if _writes_trace:
		_trace.gestes.append_array([snappedf(_tick / float(TICKS_PER_S), 0.001), kind, 0, snappedf(place.x, 0.1), snappedf(place.y, 0.1), snappedf(slide.x, 0.1), snappedf(slide.y, 0.1)])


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
