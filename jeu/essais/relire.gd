# Tells the flights and the time at each point of the road, since the first move, of a game kept as lines of traces.jsonl, by the user or by the robot (trace=1).
# godot --headless --path jeu res://essais/relire.tscn -- niveau=res://niveaux/tutoriel.json trace=/avis/traces.jsonl session=8ec68dcbe5ebbe95 passe=raccourci [de=190] [a=222] [sortie=/tmp/v.jsonl]
extends Node3D

const Flights := preload("res://essais/vols.gd")
const MOVES_MPS := 0.5
const JUMP_MPS := 60.0  # faster than any ball: it was put back

var _values := {"niveau": "res://niveaux/tutoriel.json", "trace": "/avis/traces.jsonl", "session": "", "de": "0", "a": "1e9", "sortie": "", "passe": ""}


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		_values[parts[0]] = parts[1]
	var level := Level.open(_values.niveau)
	add_child(level)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var games := {}
	var file := FileAccess.open(_values.trace, FileAccess.READ)
	while not file.eof_reached():
		var text := file.get_line()
		var line: Variant = JSON.parse_string(text) if text else null
		if line is Dictionary and "poses" in line and (not _values.session or line.session == _values.session):
			games.get_or_add(line.session, []).append_array(line.poses)
	var out := FileAccess.open(_values.sortie, FileAccess.WRITE) if _values.sortie else null
	for session: String in games:
		for line in _read(level, games[session]):
			line.session = session
			if out:
				out.store_line(JSON.stringify(line))
			else:
				print(JSON.stringify(line))
	get_tree().quit(0)


func _read(level: Level, poses: Array) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var flights := Flights.new(level, get_world_3d().direct_space_state)
	var marks := _get_marks(level)
	var start_s := -1.0
	var old := Vector3.INF
	var old_s := 0.0
	for i in range(0, poses.size(), 11):
		var at_s: float = poses[i]
		if at_s < float(_values.de) or at_s > float(_values.a):
			continue
		var place := Vector3(poses[i + 1], poses[i + 2], poses[i + 3])
		var mps := 0.0
		var ended := {}
		if old != Vector3.INF and at_s > old_s:
			mps = Vector2(place.x - old.x, place.z - old.z).length() / (at_s - old_s)
			if place.distance_to(old) / (at_s - old_s) > JUMP_MPS:
				ended = flights.stop(old_s, old)
				if ended:
					lines.append(ended)
				mps = 0.0
		if start_s < 0.0 and mps > MOVES_MPS:
			start_s = old_s
		var road_m := _get_road_m(level, place)
		while marks and road_m >= marks[0].road_m and start_s >= 0.0:
			lines.append({"point": marks.pop_front().nom, "t": snappedf(at_s - start_s, 0.01), "v": snappedf(mps, 0.1)})
		ended = flights.look(at_s, place, mps)
		if ended:
			lines.append(ended)
		old = place
		old_s = at_s
	return lines


func _get_marks(level: Level) -> Array[Dictionary]:
	var marks: Array[Dictionary] = []
	for road in level.roads:
		for point in road.points:
			var road_m := _get_road_m(level, road.get_place(point.at_m))
			if point.nom and road_m > level.start.at_m + 1.0:
				marks.append({"nom": point.nom, "road_m": road_m})
	marks.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.road_m < b.road_m)
	return marks


## Metres from the start of the level by the chosen road. Off this road: -1.
func _get_road_m(level: Level, place: Vector3) -> float:
	var slice := level._find_nearest(place)
	var chosen := level.roads.find_custom(func(road: LevelRoad) -> bool: return road.name == _values.passe)
	if chosen <= 0:
		return slice.at_m if slice in level.roads[0].slices else -1.0
	var fork: Dictionary = level.forks[chosen - 1]
	if slice in level.roads[chosen].slices:
		return fork.from_m + slice.at_m
	if slice.at_m <= fork.from_m:
		return slice.at_m
	return slice.at_m - fork.to_m + fork.from_m + level.roads[chosen].slices[-1].at_m if slice.at_m >= fork.to_m else -1.0
