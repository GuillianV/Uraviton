# Every text that the player reads, from textes.json: one key, one text. Another text = another line there, nothing here.
class_name Texts

const FILE: JSON = preload("res://textes/textes.json")


## A key that is not in the file is an error, and is written as it is: it is seen on the screen and in the tests.
static func read(key: String) -> String:
	if key not in FILE.data:
		push_error("textes.json n'a pas la clé « %s »" % key)
		return key
	return FILE.data[key]
