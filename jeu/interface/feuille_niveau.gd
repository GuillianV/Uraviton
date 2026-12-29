# The sheet of a level: the record of the player, their best times, « Jouer ».
extends Sheet

const RECORD_SIZE := 46
const RECORD_Y := 92.0
const TABLE_TITLE_Y := 143.0
const TABLE_TOP := 159.0
const ROW_HEIGHT := 42.0
const ROW_TEXT_SIZE := 18
const LINE := Color("e6d8b6")
const MONTHS: Array[String] = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"]
const DAY_S := 86400

signal play_pressed

var _level_name := ""
var _times: Array[Dictionary] = []

@onready var _record: TimeDigits = $Papier/Record
@onready var _rows: Array[TimeDigits] = [$Papier/Temps1, $Papier/Temps2, $Papier/Temps3]


func _ready() -> void:
	super()
	_main.tapped.connect(_answer.bind(play_pressed))


## times: what GameMemory.best_times gives, {time_s, day}, the fastest first. None: the level was never finished.
func show_level(level_name: String, times: Array[Dictionary]) -> void:
	_level_name = level_name
	_times = times.slice(0, _rows.size())
	_record.visible = not _times.is_empty()
	for i in _rows.size():
		_rows[i].visible = _has_table() and i < _times.size()
		if i < _times.size():
			_rows[i].show_time(_times[i].time_s)
	if _times:
		_record.show_time(_times[0].time_s)
	if _has_table():
		_open(TABLE_TOP + _times.size() * ROW_HEIGHT)
	else:
		_open(115.0 if _times else 90.0)


## One time alone is the record: said once.
func _has_table() -> bool:
	return _times.size() > 1


func _draw_content() -> void:
	_paper._write(_level_name, Vector2(SIDE, TITLE_Y), TITLE_SIZE)
	if not _times:
		_paper._write("Pas encore de temps.", Vector2(SIDE, 78.0), TEXT_SIZE)
		return
	_paper._write("Ton record", Vector2(SIDE + _record.get_width() + 16.0, RECORD_Y), TEXT_SIZE)
	if not _has_table():
		return
	_paper._write("Tes trois meilleurs temps" if _times.size() == 3 else "Tes meilleurs temps", Vector2(SIDE, TABLE_TITLE_Y), SMALL_SIZE)
	_paper.draw_rect(Rect2(0.0, TABLE_TOP, _paper.size.x, ROW_HEIGHT), LINE)
	for i in _times.size():
		var y := TABLE_TOP + (i + 0.5) * ROW_HEIGHT
		_paper._write(str(i + 1), Vector2(SIDE, y), ROW_TEXT_SIZE)
		_paper._write(write_day(_times[i].get("day", ""), Time.get_date_string_from_system()), Vector2(SIDE + 36.0, y), ROW_TEXT_SIZE)


## « aujourd’hui », « hier », « 3 mai », and the year when it is another one. day and today: 2026-12-29. A damaged day is not written.
static func write_day(day: String, today: String) -> String:
	var parts := day.split("-")
	if parts.size() != 3 or parts[1].to_int() not in range(1, 13) or parts[2].to_int() not in range(1, 32):
		return ""
	var age_s := Time.get_unix_time_from_datetime_string(today) - Time.get_unix_time_from_datetime_string(day)
	if age_s == 0:
		return "aujourd’hui"
	if age_s == DAY_S:
		return "hier"
	var number := parts[2].to_int()
	var written := "%s %s" % ["1er" if number == 1 else str(number), MONTHS[parts[1].to_int() - 1]]
	return written if day.left(4) == today.left(4) else "%s %s" % [written, parts[0]]
