# What the tests share. It has no scene: it is not a test.
extends Node

var _failures := PackedStringArray()


## Reads what the game says to the page: off the browser, the journal prints it.
class JournalReader extends Logger:
	var lines: Array[Dictionary] = []

	func _log_message(message: String, _is_error: bool) -> void:
		if message.begins_with("JOURNAL "):
			lines.append(JSON.parse_string(message.trim_prefix("JOURNAL ")))

	func find(kind: String) -> Array[Dictionary]:
		return lines.filter(func(line: Dictionary) -> bool: return line.kind == kind)


func _check(rule: String, is_true: bool) -> void:
	print("%s : %s" % ["oui" if is_true else "NON", rule])
	if not is_true:
		_failures.append(rule)


## The failures come last: outils/jeu.py shows the end of what a test prints.
func _quit() -> void:
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)
