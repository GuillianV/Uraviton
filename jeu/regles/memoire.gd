# What the game keeps on this phone from one visit to the next: best times, chosen ball, feats, places already touched. Nothing leaves the phone.
# Every change is written at once. A missing or damaged file gives a new player; a damaged line is forgotten, the others stay.
class_name GameMemory
extends RefCounted

const SAVED_PATH := "user://memoire.json"
const BEST_COUNT := 3
const FIRST_BALL := "rouge"
const FIRST_FINISH := "arrivee"
## Each feat, in the order of PLAN.md, and the ball that it gives. How they are recognized: succes.gd.
const FEATS := {"arrivee": "jaune", "minute": "bleue", "sans_chute": "pasteque", "mat_en_vol": "ballon", "mur": "agate", "grand_vol": "galet"}

## In the order they were obtained.
var feats: Array[String] = []
## The first ball, then those of the feats.
var balls: Array[String]:
	get:
		var owned: Array[String] = [FIRST_BALL]
		for feat in feats:
			owned.append(FEATS[feat])
		return owned
## Change it with choose_ball.
var ball_id := FIRST_BALL
## Of the island: 0 the first day, 1 after a first finish.
var stage: int:
	get:
		return 1 if FIRST_FINISH in feats else 0

var _path: String
var _times := {}  # number of the level, as text -> its best times
var _touched: Array[String] = []


func _init(path := SAVED_PATH) -> void:
	_path = path
	_load()


## The fastest first, 3 at most: {time_s, day}. day is that of the phone, as Time.get_date_string_from_system() writes it: 2026-12-29.
func best_times(level: int) -> Array[Dictionary]:
	var times: Array[Dictionary] = []
	times.assign(_times.get(str(level), []))
	return times


func add_time(level: int, time_s: float) -> void:
	var times := best_times(level)
	times.append({"time_s": snappedf(time_s, 0.01), "day": Time.get_date_string_from_system()})
	_times[str(level)] = _keep_best(times)
	_save()


func add_feat(feat: String) -> void:
	assert(feat in FEATS)
	if feat not in feats:
		feats.append(feat)
		_save()


## Only a ball that the player has.
func choose_ball(id: String) -> void:
	if id in balls:
		ball_id = id
		_save()


func is_touched(place: String) -> bool:
	return place in _touched


func touch_place(place: String) -> void:
	if place not in _touched:
		_touched.append(place)
		_save()


## Of two equal times, the older one stays first.
func _keep_best(times: Array[Dictionary]) -> Array[Dictionary]:
	var sorted: Array[Dictionary] = []
	for time in times:
		var rank := sorted.size()
		while rank > 0 and time.time_s < sorted[rank - 1].time_s:
			rank -= 1
		sorted.insert(rank, time)
	return sorted.slice(0, BEST_COUNT)


func _save() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file:  # else the phone refuses to keep anything: the game goes on without
		file.store_string(JSON.stringify({"times": _times, "feats": feats, "ball": ball_id, "touched": _touched}))


func _load() -> void:
	if not FileAccess.file_exists(_path):
		return
	var json := JSON.new()  # unlike JSON.parse_string, says nothing when the text is damaged
	if json.parse(FileAccess.get_file_as_bytes(_path).get_string_from_utf8()) or json.data is not Dictionary:
		return
	var kept: Dictionary = json.data
	for feat: Variant in _get_list(kept, "feats"):
		if feat is String and feat in FEATS and feat not in feats:
			feats.append(feat)
	for place: Variant in _get_list(kept, "touched"):
		if place is String:
			_touched.append(place)
	var ball: Variant = kept.get("ball")
	if ball is String and ball in balls:
		ball_id = ball
	var levels: Variant = kept.get("times")
	if levels is Dictionary:
		for level: String in levels:
			var times: Array[Dictionary] = []
			times.assign(_get_list(levels, level).filter(_is_time))
			_times[level] = _keep_best(times)


func _get_list(from: Dictionary, key: String) -> Array:
	var found: Variant = from.get(key)
	return found if found is Array else []


func _is_time(line: Variant) -> bool:
	return line is Dictionary and line.get("time_s") is float and line.time_s > 0.0 and line.get("day") is String
