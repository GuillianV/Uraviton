# What the game keeps on this phone from one visit to the next: best times, chosen ball, feats, places already touched. What an account keeps is added to it by page_compte.gd.
# Every change is written at once, after what another tab has written since was added. A missing or damaged file gives a new player; a damaged line is forgotten, the others stay.
# What only a later version knows (feats, balls, words) is not shown, but goes back into the file.
class_name GameMemory
extends RefCounted

const SAVED_PATH := "user://memoire.json"
const BEST_COUNT := 3
const FIRST_BALL := "rouge"
const FIRST_FINISH := "arrivee"

## In the order they were obtained. What each one is: hauts_faits.gd.
var feats: Array[String] = []
## The first ball, then those of the feats.
var balls: Array[String]:
	get:
		var owned: Array[String] = [FIRST_BALL]
		for feat in feats:
			if Feats.ALL[feat].ball:
				owned.append(Feats.ALL[feat].ball)
		return owned
## Change it with choose_ball.
var ball_id := FIRST_BALL
## False while the player has not chosen one on this phone: the one of the account may then come.
var is_ball_chosen := false
## Of the island: 0 the first day, 1 after a first finish.
var stage: int:
	get:
		return 1 if FIRST_FINISH in feats else 0

var _path: String
var _text := ""  # of the file, when it was last read or written
var _times := {}  # number of the level, as text -> its best times
var _touched: Array[String] = []
var _feat_infos := {}  # feat -> what feat_info gives
var _later_feats: Array[String] = []
var _later_ball := ""  # chosen
var _later_words := {}


func _init(path := SAVED_PATH) -> void:
	_path = path
	_load()


## The fastest first, 3 at most: {time_s, day, ball}. No ball when it is not known: before the game kept it. day is that of the phone, as Time.get_date_string_from_system() writes it: 2026-12-29.
func best_times(level: int) -> Array[Dictionary]:
	var times: Array[Dictionary] = []
	times.assign(_times.get(str(level), []).duplicate(true))
	for time in times:
		if time.get("ball") not in Balls.NAMES:
			time.erase("ball")
	return times


## The levels that have times.
func get_levels() -> Array[int]:
	var levels: Array[int] = []
	for level: String in _times:
		if level.to_int() > 0:
			levels.append(level.to_int())
	return levels


## In hundredths of a second, as it is shown.
static func get_cs(time: Dictionary) -> int:
	return roundi(time.time_s * 100.0)


## ball: the one that rolled.
func add_time(level: int, time_s: float, ball := ball_id) -> void:
	add_finish(level, time_s, ball, [])


## level: where it was done. 0: not known.
func add_feat(feat: String, level := 0) -> void:
	_load()
	if _note_feat(feat, level):
		_save()


## A time and the feats of the same game, written once.
func add_finish(level: int, time_s: float, ball: String, new_feats: Array[String]) -> void:
	_load()
	_add_times(str(level), [{"time_s": snappedf(time_s, 0.01), "day": Time.get_date_string_from_system(), "ball": ball}])
	for feat in new_feats:
		_note_feat(feat, level)
	_save()


## Where and when a feat was obtained: {level, day}, the day as in best_times. Empty when it is not known: not obtained, or before the game kept it.
func feat_info(feat: String) -> Dictionary:
	return _feat_infos.get(feat, {}).duplicate()


## Only a ball that the player has.
func choose_ball(id: String) -> void:
	_load()
	if id in balls:
		ball_id = id
		_later_ball = ""
		is_ball_chosen = true
		_save()


## Adds what an account keeps and this phone does not. Nothing that is here goes, but for a time that three others beat. Written once, and only if something is new.
## times: {level, time_s, day, ball}, no ball when it is not known. new_feats: feat -> what feat_info gives. ball: the one chosen elsewhere, or "".
func merge(times: Array[Dictionary], new_feats: Dictionary, ball: String) -> void:
	_load()
	var before := _write()
	for time in times:
		var added := time.duplicate()
		added.erase("level")
		_add_new_times(str(time.level), [added])
	for feat: String in new_feats:
		if feat not in feats:
			feats.append(feat)
			if new_feats[feat]:
				_feat_infos[feat] = new_feats[feat]
	if not is_ball_chosen and ball in balls:
		ball_id = ball
		is_ball_chosen = true
		_later_ball = ""
	if _write() != before:
		_save()


func is_touched(place: String) -> bool:
	return place in _touched


func touch_place(place: String) -> void:
	_load()
	if place not in _touched:
		_touched.append(place)
		_save()


## Whether it is new.
func _note_feat(feat: String, level: int) -> bool:
	assert(feat in Feats.ALL)
	if feat in feats:
		return false
	feats.append(feat)
	if level:
		_feat_infos[feat] = {"level": level, "day": Time.get_date_string_from_system()}
	return true


## Without those that are already there.
func _add_new_times(level: String, times: Array) -> void:
	var known: Array = _times.get(level, [])
	_add_times(level, times.filter(func(time: Dictionary) -> bool:
		return not known.any(func(other: Dictionary) -> bool: return get_cs(other) == get_cs(time) and other.day == time.day)))


func _add_times(level: String, times: Array) -> void:
	var all: Array[Dictionary] = []
	all.assign(_times.get(level, []) + times)
	_times[level] = _keep_best(all)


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
	var text := _write()
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file and file.store_string(text):  # else the phone refuses to keep anything: the game goes on without
		_text = text


func _write() -> String:
	var words := {"times": _times, "feats": feats + _later_feats, "ball": _later_ball if _later_ball else ball_id, "is_ball_chosen": is_ball_chosen or _later_ball != "", "touched": _touched, "feat_infos": _feat_infos}
	return JSON.stringify(words.merged(_later_words))


## Adds what the file holds and this memory does not: all of it at the start, then what another tab wrote. A file that is gone was taken away by the page, with the account: nothing of it stays.
func _load() -> void:
	if not FileAccess.file_exists(_path):
		if _text:
			_forget()
		return
	var text := FileAccess.get_file_as_bytes(_path).get_string_from_utf8()
	if text == _text:
		return
	_text = text
	var json := JSON.new()  # unlike JSON.parse_string, says nothing when the text is damaged
	if json.parse(text) or json.data is not Dictionary:
		return
	var kept: Dictionary = json.data
	var infos: Variant = kept.get("feat_infos")  # not in the files written before the feats had a list
	for feat: Variant in _get_list(kept, "feats"):
		if feat is not String or feat in feats or feat in _later_feats:
			continue
		var info: Variant = infos.get(feat) if infos is Dictionary else null
		if feat not in Feats.ALL:
			_later_feats.append(feat)
			if info != null:
				_feat_infos[feat] = info
			continue
		feats.append(feat)
		if info is Dictionary and info.get("level") is float and info.level >= 1.0 and info.get("day") is String:
			_feat_infos[feat] = {"level": int(info.level), "day": info.day}
	for place: Variant in _get_list(kept, "touched"):
		if place is String and place not in _touched:
			_touched.append(place)
	var ball: Variant = kept.get("ball")
	if ball is String and (ball != FIRST_BALL or kept.get("is_ball_chosen") is bool and kept.is_ball_chosen):  # is_ball_chosen: not in the older files
		is_ball_chosen = ball in balls
		ball_id = ball if is_ball_chosen else FIRST_BALL
		_later_ball = "" if is_ball_chosen else ball
	var levels: Variant = kept.get("times")
	if levels is Dictionary:
		for level: String in levels:
			var times := _get_list(levels, level).filter(_is_time)
			for time: Dictionary in times:
				if time.get("ball") is not String:
					time.erase("ball")
			_add_new_times(level, times)
	for word: String in kept:
		if word not in ["times", "feats", "ball", "is_ball_chosen", "touched", "feat_infos"]:
			_later_words[word] = kept[word]


func _forget() -> void:
	_text = ""
	feats.clear()
	ball_id = FIRST_BALL
	is_ball_chosen = false
	_times.clear()
	_touched.clear()
	_feat_infos.clear()
	_later_feats.clear()
	_later_ball = ""
	_later_words.clear()


func _get_list(from: Dictionary, key: String) -> Array:
	var found: Variant = from.get(key)
	return found if found is Array else []


func _is_time(line: Variant) -> bool:
	return line is Dictionary and line.get("time_s") is float and line.time_s > 0.0 and line.get("day") is String
