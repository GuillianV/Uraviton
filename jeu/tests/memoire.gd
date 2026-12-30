# What the game keeps: written, read again by another memory as after a restart, and a missing or damaged file that stops nothing.
# godot --headless --path jeu --fixed-fps 60 res://tests/memoire.tscn
extends Node3D

## What the file holds -> what must be left of it: times of level 1, feats, ball, places touched.
const DAMAGED := {
	"": [[], [], "rouge", false],
	"{\"times\":{\"1\":[{\"time_s\":3": [[], [], "rouge", false],
	"[1, 2]": [[], [], "rouge", false],
	"null": [[], [], "rouge", false],
	"{\"times\":[],\"feats\":{},\"ball\":7,\"touched\":\"arbre\"}": [[], [], "rouge", false],
	"{\"times\":{\"1\":5},\"feats\":[\"mur\",\"inconnu\",3,\"mur\"],\"ball\":\"galet\",\"touched\":[null,\"arbre\"]}": [[], ["mur"], "rouge", true],
	"{\"times\":{\"1\":[{\"time_s\":30,\"day\":\"2026-12-01\"},{\"time_s\":-1,\"day\":\"x\"},{\"time_s\":\"2\",\"day\":\"x\"},{\"day\":\"x\"},{\"time_s\":4},9,{\"time_s\":20,\"day\":\"2026-12-02\"}]},\"feats\":[\"mur\"],\"ball\":\"agate\"}": [[20.0, 30.0], ["mur"], "agate", false],
}

var _path := "user://test_memoire_%d.json" % OS.get_process_id()
var _failures := PackedStringArray()


func _ready() -> void:
	_check_new_player()
	_check_kept()
	_check_damaged()
	_check_older_file()
	_check_time_balls()
	_check_no_room()
	DirAccess.remove_absolute(_path)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check_new_player() -> void:
	var memory := GameMemory.new(_path)
	_check("sans fichier : aucun temps, aucun succès, la rouge, le premier jour", _read(memory) == [[], [], "rouge", false] and memory.balls == ["rouge"] and memory.stage == 0)


func _check_kept() -> void:
	var memory := GameMemory.new(_path)
	for time_s: float in [31.5, 45.41, 27.13, 60.0, 29.9]:
		memory.add_time(1, time_s)
	memory.add_time(2, 12.0)
	memory.choose_ball("agate")
	_check("une boule pas encore gagnée ne se choisit pas", memory.ball_id == "rouge")
	memory.add_feat("mur")
	memory.add_feat("mur")
	_check("un succès autre qu'une arrivée laisse l'île au premier jour", memory.stage == 0)
	memory.add_feat("arrivee")
	memory.choose_ball("agate")
	memory.touch_place("arbre")
	var again := GameMemory.new(_path)
	_check("relue : %s" % [_read(again)], _read(again) == [[27.13, 29.9, 31.5], ["mur", "arrivee"], "agate", true])
	_check("relue : le jour de chaque temps", again.best_times(1).all(func(time: Dictionary) -> bool: return time.day == Time.get_date_string_from_system()))
	_check("relue : un autre niveau a ses temps, un niveau jamais fini n'en a pas", again.best_times(2).size() == 1 and again.best_times(3).is_empty())
	_check("relue : les boules gagnées et l'île d'après une arrivée", again.balls == ["rouge", "agate", "jaune"] and again.stage == 1)
	_check("relue : un lieu pas touché ne l'est pas", not again.is_touched("atelier"))
	again.add_time(1, 28.0)
	_check("un temps de plus après la relecture se range avec les autres", _read(GameMemory.new(_path))[0] == [27.13, 28.0, 29.9])


func _check_damaged() -> void:
	for text: String in DAMAGED:
		_write(text)
		var found := _read(GameMemory.new(_path))
		_check("abîmé « %s » : %s" % [text.left(60), found], found == DAMAGED[text])
		var memory := GameMemory.new(_path)
		memory.add_time(1, 10.0)
		_check("  et il se remplit de nouveau", _read(GameMemory.new(_path))[0][0] == 10.0)


## Written by version 13, then what the new one adds to it.
func _check_older_file() -> void:
	const OLDER := "{\"ball\":\"agate\",\"feats\":[\"arrivee\",\"mur\"],\"times\":{\"1\":[{\"day\":\"2026-12-29\",\"time_s\":27.13}]},\"touched\":[\"arbre\"]}"
	_write(OLDER)
	var memory := GameMemory.new(_path)
	_check("ancien fichier : rien n'est perdu", _read(memory) == [[27.13], ["arrivee", "mur"], "agate", true] and memory.stage == 1)
	_check("ancien fichier : ni niveau ni date pour ses hauts faits", memory.feat_info("mur") == {} and memory.feat_info("grand_vol") == {})
	memory.add_feat("mur", 1)
	memory.add_feat("grand_vol", 2)
	var again := GameMemory.new(_path)
	_check("un ancien refait reste sans date, le nouveau a son niveau et son jour : %s" % again.feat_info("grand_vol"), again.feat_info("mur") == {} and again.feat_info("grand_vol") == {"level": 2, "day": Time.get_date_string_from_system()})
	_check("  et rien n'est perdu non plus", _read(again) == [[27.13], ["arrivee", "mur", "grand_vol"], "agate", true])
	_write("{\"feats\":[\"mur\",\"minute\",\"arrivee\"],\"feat_infos\":{\"mur\":{\"level\":\"1\",\"day\":\"x\"},\"minute\":7,\"arrivee\":{\"level\":1,\"day\":\"2026-12-30\"},\"grand_vol\":{\"level\":1,\"day\":\"x\"}}}")
	var damaged := GameMemory.new(_path)
	_check("niveaux et jours abîmés : oubliés, les bons restent", damaged.feats == ["mur", "minute", "arrivee"] and damaged.feat_info("mur") == {} and damaged.feat_info("minute") == {} and damaged.feat_info("grand_vol") == {} and damaged.feat_info("arrivee") == {"level": 1, "day": "2026-12-30"})


## The ball of each time. The file is one of version 22, with everything it could hold.
func _check_time_balls() -> void:
	const OLDER := "{\"ball\":\"jaune\",\"feat_infos\":{\"mur\":{\"day\":\"2026-12-30\",\"level\":1}},\"feats\":[\"arrivee\",\"mur\"],\"times\":{\"1\":[{\"day\":\"2026-12-29\",\"time_s\":27.13},{\"day\":\"2026-12-30\",\"time_s\":31.5}],\"2\":[{\"day\":\"2026-12-30\",\"time_s\":40.0}]},\"touched\":[\"arbre\"]}"
	_write(OLDER)
	var memory := GameMemory.new(_path)
	var older: Array[Dictionary] = [{"day": "2026-12-29", "time_s": 27.13}, {"day": "2026-12-30", "time_s": 31.5}]
	_check("temps d'avant : gardés tels quels, sans Uravi", memory.best_times(1) == older)
	memory.add_time(1, 29.0)
	memory.choose_ball("agate")
	memory.add_time(1, 28.0, "jaune")
	var today := Time.get_date_string_from_system()
	var again := GameMemory.new(_path)
	_check("relue : chaque nouveau temps a son Uravi, l'ancien n'en a pas : %s" % [again.best_times(1)], again.best_times(1) == ([older[0], {"day": today, "time_s": 28.0, "ball": "jaune"}, {"day": today, "time_s": 29.0, "ball": "jaune"}] as Array[Dictionary]))
	_check("  et rien d'autre n'est perdu", _read(again) == [[27.13, 28.0, 29.0], ["arrivee", "mur"], "agate", true] and again.feat_info("mur") == {"level": 1, "day": "2026-12-30"} and again.best_times(2) == ([{"day": "2026-12-30", "time_s": 40.0}] as Array[Dictionary]))
	_write("{\"times\":{\"1\":[{\"time_s\":20,\"day\":\"x\",\"ball\":\"inconnue\"},{\"time_s\":30,\"day\":\"x\",\"ball\":7}]}}")
	var damaged := GameMemory.new(_path).best_times(1)
	_check("Uravi abîmé : oublié, son temps reste", damaged.size() == 2 and not damaged[0].has("ball") and not damaged[1].has("ball"))


func _check_no_room() -> void:
	var memory := GameMemory.new("user://dossier_absent/memoire.json")
	memory.add_time(1, 10.0)
	_check("un téléphone qui ne garde rien : le jeu continue", memory.best_times(1).size() == 1)


func _write(text: String) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read(memory: GameMemory) -> Array:
	return [memory.best_times(1).map(func(time: Dictionary) -> float: return time.time_s), memory.feats, memory.ball_id, memory.is_touched("arbre")]


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)
