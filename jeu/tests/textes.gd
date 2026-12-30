# Every key that the code reads is in textes.json, and every place, feat, ball and level has its text.
extends Node

const TREE := preload("res://interface/feuille_arbre.gd")
const WORKSHOP := preload("res://interface/feuille_atelier.gd")
const SKIPPED: Array[String] = ["tests", "essais", "addons"]

var _failures := 0


func _ready() -> void:
	var keys: Array = Texts.FILE.data.keys()
	var used := _find_keys("res://")
	_check("le code lit des textes (%d)" % used.size(), used.size() > 5)
	used.append_array(PlaceNames.NAMES.values() + TREE.TEXTS.values() + WORKSHOP.NAMES.values())
	used.append_array(Home.LEVELS.values().map(func(level: Dictionary) -> String: return level.name))
	for key: String in used:
		_check("« %s » est dans textes.json" % key, key in keys)
	_check("chaque Uravi a son nom", WORKSHOP.NAMES.keys() == Balls.NAMES.keys())
	_check("chaque haut fait a son texte", FeatWatcher.FIRST_GIVEN.all(func(feat: String) -> bool: return feat in TREE.TEXTS) and "arrivee" in TREE.TEXTS)
	for key: String in keys:
		_check("« %s » n'est pas vide" % key, Texts.FILE.data[key] is String and Texts.FILE.data[key].strip_edges())
		_check("« %s » sert à quelque chose" % key, key in used or key.begins_with("bench_"))  # those of the bench are not in the game
	get_tree().quit(1 if _failures else 0)


func _check(rule: String, is_true: bool) -> void:
	if not is_true:
		_failures += 1
		printerr("ECHEC ", rule)


## What is written between the quotes of each Texts.read("...").
func _find_keys(folder: String) -> Array:
	var call := RegEx.create_from_string("Texts\\.read\\(\"([^\"]*)\"\\)")
	var found := []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append_array(call.search_all(FileAccess.get_file_as_string(folder.path_join(file))).map(func(one: RegExMatch) -> String: return one.get_string(1)))
	for inner in DirAccess.get_directories_at(folder):
		if inner not in SKIPPED and not inner.begins_with("."):
			found.append_array(_find_keys(folder.path_join(inner)))
	return found
