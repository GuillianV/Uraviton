# A day in words: « Aujourd’hui », « Hier », « 28 décembre », « 1er décembre », « 22 septembre 2025 » when it is of another year.
class_name DayWords
extends RefCounted

const DAY_S := 86400
const MONTHS: Array[String] = ["month_1", "month_2", "month_3", "month_4", "month_5", "month_6", "month_7", "month_8", "month_9", "month_10", "month_11", "month_12"]


## Both as Time.get_date_string_from_system() writes them: 2026-12-29. "" when the day is not one.
static func write(day: String, today: String) -> String:
	var parts := day.split("-")
	if parts.size() != 3 or parts[1].to_int() not in range(1, 13) or parts[2].to_int() < 1:
		return ""
	if day == today:
		return Texts.read("day_today")
	if day == Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(today) - DAY_S):
		return Texts.read("day_yesterday")
	var number := Texts.read("day_first") if parts[2].to_int() == 1 else str(parts[2].to_int())
	var words := "%s %s" % [number, Texts.read(MONTHS[parts[1].to_int() - 1])]
	return words if parts[0] == today.get_slice("-", 0) else "%s %s" % [words, parts[0]]
