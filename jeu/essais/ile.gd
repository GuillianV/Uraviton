# Does the ground of the island make a ball fall that is still on the path, or keep one? One JSON line per finding, then the totals.
# godot --headless --path jeu --fixed-fps 60 res://essais/ile.tscn -- niveau=/tmp/ile.json quoi=marges sortie=/tmp/i.jsonl
#   marges   a still ball on every place of the path, on its edges and on top of its walls: metres between it and the lawn
#   tirs     balls shot from everywhere, at four speeds and twelve ways, half of them with the finger still pushing: part=0/6 graine=1 pas=3
#   traces   the real games of the user, place by place: trace=/avis/traces.jsonl session=...
#            tirs=2940,3456 plays these ones only, suivi=1 writes where they are ten times per second
# monte=0.2 lifts the lawn by as much: the alerts must then ring.
extends Node3D

const RADIUS_M := 0.5
const TICKS_PER_S := 120
const ACROSS_M := 0.1
const ALONG_M := 0.1
const SPEEDS: Array[float] = [8.0, 18.0, 27.0, 35.0]
const WAYS := 12
const MOST_BALLS := 700
const LONGEST_TICKS := 6 * TICKS_PER_S
const PUSH_PX := 10.0  # each tick: 1200 pixels per second
const PUSH_TICKS := TICKS_PER_S
const FREE_PUSH_TICKS := 30  # one gesture of 300 pixels towards the middle of the path: does it free a ball at rest?
const FREE_WAIT_TICKS := 3 * TICKS_PER_S
const FREE_M := 1.0
const NEAR_FLOOR_M := 0.35  # floor or top of a wall this close under the ball: it is on the path
const JUMP_MPS := 60.0
const TRACE_STEP_M := 0.05


class Eye extends Camera3D:
	func get_push_heading() -> float:
		return 0.0


var _values := {"niveau": "", "quoi": "marges", "sortie": "", "part": "0/1", "graine": "1", "pas": "3", "trace": "/avis/traces.jsonl", "session": "", "monte": "0", "tirs": "", "suivi": "0"}
var _level: Level
var _eye := Eye.new()
var _ground: TriangleMesh  # all that is drawn of the island, but the water
var _lift := Vector3.ZERO
var _out: FileAccess
var _dice := RandomNumberGenerator.new()
var _waiting: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _totals := {}


func _ready() -> void:
	set_physics_process(false)
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		_values[parts[0]] = parts[1]
	_out = FileAccess.open(_values.sortie, FileAccess.WRITE)
	_lift = Vector3.UP * float(_values.monte)
	_level = Level.open(_values.niveau)
	add_child(_level)
	_read_ground()
	await get_tree().physics_frame
	await get_tree().physics_frame
	match _values.quoi:
		"marges": _measure_gaps()
		"traces": _read_traces()
		"tirs":
			_prepare_shots()
			set_physics_process(true)
			return
	_finish()


func _finish() -> void:
	_totals.quoi = "total"
	_note(_totals)
	print(JSON.stringify(_totals))
	get_tree().quit(0)


func _note(line: Dictionary) -> void:
	_out.store_line(JSON.stringify(line))


func _count(what: String) -> void:
	_totals[what] = _totals.get(what, 0) + 1


func _read_ground() -> void:
	var faces := PackedVector3Array()
	for part: MeshInstance3D in _level.find_children("*", "MeshInstance3D", true, false):
		for surface in part.mesh.get_surface_count() if part.mesh else 0:
			if part.get_active_material(surface) == Level.LAWN:
				var arrays := part.mesh.surface_get_arrays(surface)
				var corners: PackedVector3Array = part.global_transform * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
				for i: int in arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(corners.size())):
					faces.append(corners[i])
	if faces:
		_ground = TriangleMesh.new()
		_ground.create_from_faces(faces)


## The game's own rule. With monte= the ball is lowered instead: the same thing.
func _is_in_lawn(place: Vector3) -> bool:
	return _level.is_in_lawn(place - _lift)


func _is_in_ground(place: Vector3) -> bool:
	return _ground != null and not _ground.intersect_segment(place + Vector3.DOWN * RADIUS_M, place + Vector3.UP * 100.0).is_empty()


func _is_too_low(place: Vector3) -> bool:
	var slice := _level._find_nearest(place)
	return place.y - RADIUS_M < slice.place.y - slice.point.chute


## Metres from the lowest point of the ball down to the lawn. Negative: a fall.
func _get_lawn_gap(place: Vector3) -> float:
	if not _level._lawn:
		return INF
	var hit := _level._lawn.intersect_segment(place + Vector3.UP * 100.0, place + Vector3.DOWN * 60.0)
	return place.y - RADIUS_M - (hit.position.y + _lift.y) if hit else INF


func _name(slice: LevelRoad.Slice, road: LevelRoad) -> String:
	return "%s / %s" % [road.name, slice.point.nom if slice.point.nom else "point %d" % slice.point.number]


func _name_place(place: Vector3) -> String:
	var slice := _level._find_nearest(place)
	for road in _level.roads:
		if slice in road.slices:
			return _name(slice, road)
	return "?"


func _round(place: Vector3) -> Array:
	return [snappedf(place.x, 0.01), snappedf(place.y, 0.01), snappedf(place.z, 0.01)]


func _cast(place: Vector3, down_m: float) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(place, place + Vector3.DOWN * down_m, 1))


# --- marges

func _measure_gaps() -> void:
	var smallest := {}
	for road in _level.roads:
		for i in road.slices.size() - 1:
			var from := road.slices[i]
			var to := road.slices[i + 1]
			if not from.has_floor:
				continue
			var steps := maxi(1, ceili(from.place.distance_to(to.place) / ALONG_M))
			for step in steps:
				var middle := from.place.lerp(to.place, float(step) / steps)
				var half_m := lerpf(from.half_m, to.half_m, float(step) / steps)
				var edge := half_m + Level.WALL_THICKNESS_M
				var side := -edge
				while side <= edge:
					var above := middle + from.right * side + Vector3.UP * (Level.WALL_HEIGHT_M + 0.3)
					var hit := _cast(above, Level.WALL_HEIGHT_M + 1.3)
					side += ACROSS_M
					if not hit:
						continue
					# On a slope the ball touches beside its lowest point, so this one is a little higher than the floor.
					var place: Vector3 = hit.position + Vector3.UP * RADIUS_M / maxf(hit.normal.y, 0.5)
					_count("places")
					var gap_m := _get_lawn_gap(place)
					if _is_in_lawn(place):
						_count("fausses_chutes")
						_note({"quoi": "fausse_chute", "ou": _name(from, road), "place": _round(place), "sous_la_pelouse_m": -gap_m})
					elif _is_too_low(place):
						_count("trop_bas")
						_note({"quoi": "trop_bas", "ou": _name(from, road), "place": _round(place)})
					var name := _name(from, road)
					if gap_m < smallest.get(name, {"marge_m": INF}).marge_m:
						smallest[name] = {"quoi": "marge", "ou": name, "marge_m": snappedf(gap_m, 0.001), "place": _round(place), "du_milieu_m": snappedf(side - ACROSS_M, 0.01), "demi_m": half_m}
	for name: String in smallest:
		_note(smallest[name])


# --- tirs

func _prepare_shots() -> void:
	_dice.seed = int(_values.graine)
	var game: Node = load("res://principal.tscn").instantiate()
	var ball := game.get_node("Bille")
	ball.camera = null
	ball.owner = null
	for part in ball.get_children():
		part.owner = ball
	var mould := PackedScene.new()
	mould.pack(ball)
	game.free()
	add_child(_eye)
	var words: PackedStringArray = _values.part.split("/")
	var number := 0
	var only: PackedStringArray = _values.tirs.split(",", false)
	for road in _level.roads:
		var next_m := _dice.randf_range(0.0, float(_values.pas))
		for slice in road.slices:
			if slice.at_m < next_m or not slice.has_floor:
				continue
			next_m = slice.at_m + float(_values.pas)
			for side: float in [-1.0, 0.0, 1.0]:
				for way in WAYS:
					for speed in SPEEDS:
						var shift := side * (slice.half_m - RADIUS_M - 0.05) * _dice.randf_range(0.9, 1.0)
						var angle := (way + _dice.randf_range(-0.5, 0.5)) * TAU / WAYS
						var is_pushed := _dice.randf() < 0.5
						number += 1
						if number % int(words[1]) != int(words[0]) or (only and str(number) not in only):
							continue
						_waiting.append({"tir": number, "de": _name(slice, road), "place": slice.place + slice.right * shift + Vector3.UP * (RADIUS_M / sqrt(1.0 / (1.0 + slice.slope * slice.slope)) + 0.01),
							"way": slice.way.rotated(Vector3.UP, angle), "mps": speed, "pousse": is_pushed})
	_totals.tirs = _waiting.size()
	# Not duplicate(): with thousands of balls Godot 4.8 crashed in it now and then.
	for shot in _waiting:
		shot.ball = mould.instantiate()
		shot.ball.camera = _eye
		shot.ball.collision_layer = 0
		shot.ball.collision_mask = 1
		shot.ball.position = shot.place


func _physics_process(_delta: float) -> void:
	while _waiting and _shots.size() < MOST_BALLS:
		var shot: Dictionary = _waiting.pop_back()
		add_child(shot.ball)
		shot.ball.linear_velocity = shot.way * shot.mps
		shot.ticks = 0
		shot.on_ground = 0
		_shots.append(shot)
	var left: Array[Dictionary] = []
	for shot in _shots:
		if _watch(shot):
			left.append(shot)
		else:
			shot.ball.queue_free()
	_shots = left
	if _shots.is_empty() and _waiting.is_empty():
		set_physics_process(false)
		_finish()


## False: this shot is over. After it touched the lawn the ball goes on, to know whether the old rule would have let it come back.
func _watch(shot: Dictionary) -> bool:
	var ball: RigidBody3D = shot.ball
	shot.ticks += 1
	if shot.ticks < 3:
		return true
	if shot.pousse and shot.ticks < PUSH_TICKS:
		ball.push(Vector2(shot.way.x, shot.way.z) * PUSH_PX)
	var place := ball.global_position
	if _values.suivi == "1" and shot.ticks % 12 == 0:
		_note({"quoi": "suivi", "tir": shot.tir, "t": shot.ticks / float(TICKS_PER_S), "place": _round(place), "v": _round(ball.linear_velocity), "contacts": ball.get_contact_count()})
	if shot.has("posee"):
		return _try_to_free(shot, place)
	var hit := _cast(place, RADIUS_M + NEAR_FLOOR_M)
	var is_on_path: bool = not hit.is_empty() and hit.normal.y > 0.5
	if not shot.has("pelouse"):
		if not shot.has("terre") and _is_in_ground(place):
			shot.terre = shot.ticks
			shot.terre_y = place.y
		if _is_in_lawn(place):
			shot.pelouse = shot.ticks
			shot.la = place
			shot.touche = ball.get_contact_count() > 0
			shot.sur = is_on_path
			_tell_sunk(shot, place)
	var is_low := _is_too_low(place)
	if is_low and not shot.has("pelouse"):
		_count("chutes_trop_bas")
		_tell_sunk(shot, place)
		_tell_long(shot, place)
		return false
	if shot.has("pelouse"):
		if shot.sur:
			_count("chutes_sur_le_chemin")
			_tell(shot, "sur_le_chemin", place)
			return false
		if is_low:
			_count("chutes_pelouse")
			if shot.touche:
				_count("contre_le_bord_puis_tombee")
				_tell(shot, "contre_le_bord_puis_tombee", place)
			return false
		if is_on_path or shot.ticks > LONGEST_TICKS:
			_count("chutes_pelouse")
			_count("serait_revenue" if is_on_path else "jamais_basse")
			_tell(shot, "serait_revenue" if is_on_path else "jamais_basse", place)
			return false
	if is_on_path:
		shot.on_ground = shot.ticks
	if shot.ticks > LONGEST_TICKS:
		if shot.ticks - shot.on_ground > TICKS_PER_S:
			if ball.linear_velocity.length() < 0.2:
				return _rest(shot, "posee_dans_un_trou", place)
			_count("en_l_air_sans_fin")
			_tell(shot, "en_l_air_sans_fin", place)
		elif is_on_path and hit.position.y > _level._find_nearest(place).place.y + 0.5 and ball.linear_velocity.length() < 0.2:
			return _rest(shot, "posee_sur_un_mur", place)
		else:
			_count("restees")
		return false
	return true


func _rest(shot: Dictionary, kind: String, place: Vector3) -> bool:
	_count(kind)
	shot.posee = kind
	shot.la = place
	shot.rest = shot.ticks
	var middle := _level._find_nearest(place).place - place
	shot.way = Vector3(middle.x, 0, middle.z).normalized()
	return true


func _try_to_free(shot: Dictionary, place: Vector3) -> bool:
	if shot.ticks - shot.rest <= FREE_PUSH_TICKS:
		shot.ball.push(Vector2(shot.way.x, shot.way.z) * PUSH_PX)
	if place.distance_to(shot.la) < FREE_M and shot.ticks - shot.rest < FREE_WAIT_TICKS:
		return true
	var is_free := place.distance_to(shot.la) >= FREE_M
	_count("liberee_par_un_geste" if is_free else "coincee")
	_tell(shot, shot.posee if is_free else "coincee", place)
	return false


func _tell(shot: Dictionary, what: String, place: Vector3) -> void:
	var at: Vector3 = shot.get("la", place)
	_note({"quoi": what, "tir": shot.tir, "graine": int(_values.graine), "de": shot.de, "mps": shot.mps, "pousse": shot.pousse, "ou": _name_place(at), "place": _round(at),
		"t": snappedf(shot.get("pelouse", shot.ticks) / float(TICKS_PER_S), 0.01), "fin": _round(place), "marge_m": snappedf(_get_lawn_gap(at), 0.01)})


## The ball went into ground that is too steep to count as lawn, and was seen sinking there before the fall.
func _tell_sunk(shot: Dictionary, place: Vector3) -> void:
	if not shot.has("terre") or shot.terre == shot.ticks:
		return
	var sunk_s: float = (shot.ticks - shot.terre) / float(TICKS_PER_S)
	_count("dans_la_terre_plus_de_0,1_s" if sunk_s > 0.1 else "dans_la_terre_moins")
	if sunk_s > 0.1:
		_note({"quoi": "dans_la_terre", "tir": shot.tir, "graine": int(_values.graine), "s": snappedf(sunk_s, 0.01), "descend_m": snappedf(shot.terre_y - place.y, 0.01), "ou": _name_place(place), "place": _round(place), "mps": shot.mps})


func _tell_long(shot: Dictionary, place: Vector3) -> void:
	_totals.vol_avant_chute_max_s = maxf(_totals.get("vol_avant_chute_max_s", 0.0), (shot.ticks - shot.on_ground) / float(TICKS_PER_S))


# --- traces

func _read_traces() -> void:
	var file := FileAccess.open(_values.trace, FileAccess.READ)
	var old := Vector3.INF
	var old_s := 0.0
	var is_lost := false
	var smallest := {"marge_m": INF}
	while not file.eof_reached():
		var text := file.get_line()
		var line: Variant = JSON.parse_string(text) if text else null
		if line is not Dictionary or "poses" not in line or line.session != _values.session:
			continue
		for i in range(0, line.poses.size(), 11):
			var at_s: float = line.poses[i]
			var place := Vector3(line.poses[i + 1], line.poses[i + 2], line.poses[i + 3])
			_count("poses")
			if old != Vector3.INF and at_s > old_s and place.distance_to(old) / (at_s - old_s) < JUMP_MPS:
				var steps := maxi(1, ceili(place.distance_to(old) / TRACE_STEP_M))
				for step in range(1, steps + 1):
					var at := old.lerp(place, float(step) / steps)
					_count("places")
					var lost := "pelouse" if _is_in_lawn(at) else "trop_bas" if _is_too_low(at) else ""
					if lost and not is_lost:
						_count("chutes")
						_note({"quoi": "chute", "par": lost, "t": snappedf(lerpf(old_s, at_s, float(step) / steps), 0.01), "ou": _name_place(at), "place": _round(at)})
					is_lost = lost != ""
					var gap_m := _get_lawn_gap(at)
					if gap_m >= 0.0 and gap_m < smallest.marge_m:
						smallest = {"quoi": "marge", "marge_m": snappedf(gap_m, 0.001), "t": snappedf(at_s, 0.01), "ou": _name_place(at), "place": _round(at)}
			else:
				is_lost = false
			old = place
			old_s = at_s
	_note(smallest)
