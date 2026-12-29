# The settings that the player may change while playing. They act at once, and the phone keeps them.
# The panel shows get_rows(), then calls change(), reset() or send().
class_name PlayerSettings
extends RefCounted

const SAVED_PATH := "user://reglages.cfg"
## The names are those of bille/conduite.tres. jeu/tests/reglages.tscn plays with both ends of each one.
const ROWS: Array[Dictionary] = [
	{"name": "push_mps_per_pixel", "label": "Accélération", "min": 0.012, "max": 0.07, "step": 0.002},
	{"name": "max_speed_mps", "label": "Vitesse maximum", "min": 7.0, "max": 16.0, "step": 0.5},
	{"name": "push_spread_s", "label": "Poids", "min": 0.0, "max": 0.5, "step": 0.05},
	{"name": "turn_strength", "label": "Maniabilité", "min": 0.4, "max": 2.0, "step": 0.1},
	{"name": "drag_per_s", "label": "Freinage", "min": 0.2, "max": 1.5, "step": 0.05},
	{"name": "wall_bounce", "label": "Rebond", "min": 0.2, "max": 0.95, "step": 0.05},
]
const SMALLEST_STEP := 0.001  # a slider gives 0.30000000000000004

var _live: DrivingSettings
var _ours: DrivingSettings  # as in the file, never changed
var _path: String


func _init(live: DrivingSettings, path := SAVED_PATH) -> void:
	_live = live
	_ours = ResourceLoader.load(live.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	_path = path
	_load()


## One line for each setting: name, label, min, max, step, value.
func get_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for row in ROWS:
		rows.append(row.merged({"value": _live.get(row.name)}))
	return rows


func change(name: String, value: float) -> void:
	_apply(name, value)
	_save()


func reset() -> void:
	for row in ROWS:
		_live.set(row.name, _ours.get(row.name))
	_save()


func send() -> void:
	var values := {}
	for row in ROWS:
		values[row.name] = _live.get(row.name)
	Journal.send_settings(values)


func _apply(name: String, value: float) -> void:
	var row: Dictionary = ROWS[ROWS.find_custom(func(one: Dictionary) -> bool: return one.name == name)]
	_live.set(name, snappedf(clampf(value, row.min, row.max), SMALLEST_STEP))


## A kept value is forgotten when ours changed since: a new version must be felt as we made it.
func _load() -> void:
	var file := ConfigFile.new()
	file.load(_path)
	for row in ROWS:
		var ours: float = _ours.get(row.name)
		var is_kept: bool = is_equal_approx(file.get_value("ours", row.name, INF), ours)
		_apply(row.name, file.get_value("player", row.name, ours) if is_kept else ours)


func _save() -> void:
	var file := ConfigFile.new()
	for row in ROWS:
		file.set_value("ours", row.name, _ours.get(row.name))
		file.set_value("player", row.name, _live.get(row.name))
	file.save(_path)
