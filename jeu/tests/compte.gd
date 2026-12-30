# The account, with a false page that answers as docs/developpeur/page/CONTRAT.md says: no answer changes nothing, what the account keeps is added, a false message is forgotten, a second account has its own file.
# That both sides check where a message comes from is only seen in a browser: espace/developpeur/navigateur_compte.py
# godot --headless --path jeu --fixed-fps 60 res://tests/compte.tscn
extends Node

const HOME := preload("res://accueil/accueil.tscn")
const GAME := preload("res://principal.tscn")
const SECOND := "_test%d"
const BESIDE_FRIENDS := Vector2(2.4, 1.2)  # on the land at both stages, too near them for the ball
const LIMIT_MS := 20000
## As version 22 wrote it: what the user has on the phone.
const OLDER := "{\"ball\":\"jaune\",\"feat_infos\":{\"mur\":{\"day\":\"2026-12-30\",\"level\":1}},\"feats\":[\"arrivee\",\"mur\"],\"times\":{\"1\":[{\"day\":\"2026-12-29\",\"time_s\":27.13},{\"day\":\"2026-12-30\",\"time_s\":31.5}]},\"touched\":[\"livre\"]}"
const GUEST := {"type": "etat", "joueur": null, "memoire": "", "apres": null}
const TIME := {"niveau": 1, "parcours": 1, "temps_cs": 2000, "boule": "agate", "jour": "2026-12-28"}
const FEAT := {"nom": "minute", "niveau": 1, "jour": "2026-12-28"}

var _path := "user://compte_%d.json" % OS.get_process_id()
var _second := SECOND % OS.get_process_id()
var _told: Array[Dictionary] = []  # what the page has received
var _failures := PackedStringArray()


func _ready() -> void:
	AccountPage.told.connect(func(message: Dictionary) -> void: _told.append(message))
	await _check_silence()
	await _check_friends()
	_check_older_file()
	_check_added()
	_check_ball()
	_check_false_messages()
	_check_second_account()
	await _check_island()
	await _check_finish()
	for path: String in [_path, _get_second_path()]:
		DirAccess.remove_absolute(path)
	for failure in _failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if _failures else 0)


func _check_silence() -> void:
	var memory := _get_older()
	var home := _open(memory)
	await home.prepare()
	await _wait(30)
	_check("sans réponse : l'île dit « pret » et rien d'autre", _told == ([{"type": "pret"}] as Array[Dictionary]))
	_check("sans réponse : aucune feuille de la page ne s'ouvre", not home.open_account("amis") and _told.size() == 1)
	_check("sans réponse : même île, même mémoire, même fichier", home.is_inside_tree() and home.memory == memory and _read_file() == OLDER)
	_check("sans réponse : pas d'amis, ni image, ni nom, ni rien qui arrête la boule", not _has_friends(home) and not _has_friends_name(home) and _keeps_friends_place(home))
	AccountPage.tell_progress(memory)
	_check("sans réponse : la progression ne part pas", _told.size() == 1)
	home.free()


## The page answers late, to a guest, while the ball is where the friends stand.
func _check_friends() -> void:
	var home := _open(_get_older())
	await home.prepare()
	var ball: HomeBall = home.get_node("Boule")
	ball._place = BESIDE_FRIENDS
	_say(GUEST)
	await _wait(10)
	_check("amis : la boule est à leur place, ils attendent", AccountPage.is_there and not _has_friends(home) and _keeps_friends_place(home))
	ball._place = Vector2.ZERO
	await _wait(3)
	_check("amis : la boule partie, ils sont là avec leur nom et l'arrêtent", _has_friends(home) and _has_friends_name(home) and not _keeps_friends_place(home))
	_told.clear()
	var zone := home.get_zone("amis")
	for is_pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = zone.get_center()
		event.pressed = is_pressed
		Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
		await _wait(1)
	await _wait(3)
	_check("amis : un appui demande leur feuille à la page, pour l'invité aussi, et l'île ne bouge pas", _told == ([{"type": "ouvrir", "ecran": "amis"}] as Array[Dictionary]) and home.place == "" and home.is_still())
	_check("amis : leur nom part au premier appui, pas eux", _has_friends(home) and not _has_friends_name(home) and home.memory.is_touched("amis"))
	home.free()
	var first_day := _open(_get_memory("{}"))
	await first_day.prepare()
	await _wait(3)
	_check("amis : rien le premier jour", not _has_friends_name(first_day) and _keeps_friends_place(first_day) and first_day.find_place(first_day.get_zone("amis").get_center()) == "")
	first_day.free()


func _has_friends(home: Home) -> bool:
	return home._island._friends.visible


func _has_friends_name(home: Home) -> bool:
	return "amis" in home._buttons._names._shown


## True when the ball can be there.
func _keeps_friends_place(home: Home) -> bool:
	return home._places.keep_in(BESIDE_FRIENDS) == BESIDE_FRIENDS


func _check_older_file() -> void:
	var memory := _get_older()
	_check("ancien fichier : temps, hauts faits, dates et Uravi relus tels quels", _is_as_older(memory))
	_check("ancien fichier : l'Uravi choisi l'est toujours, la rouge ne l'a jamais été", memory.is_ball_chosen and not _get_memory("{\"ball\":\"rouge\"}").is_ball_chosen)
	_sign_in(memory)
	var expected := {"type": "progression", "memoire": "", "boule": "jaune",
		"temps": [{"niveau": 1, "parcours": 1, "temps_cs": 2713, "boule": null, "jour": "2026-12-29"}, {"niveau": 1, "parcours": 1, "temps_cs": 3150, "boule": null, "jour": "2026-12-30"}],
		"hauts_faits": [{"nom": "arrivee", "niveau": null, "jour": null}, {"nom": "mur", "niveau": 1, "jour": "2026-12-30"}]}
	_check("un compte arrive : tout ce que le téléphone garde part, comme dans le contrat", _told.size() == 1 and JSON.parse_string(JSON.stringify(_told[0])) == JSON.parse_string(JSON.stringify(expected)))


func _check_added() -> void:
	var memory := _get_older()
	_sign_in(memory)
	_say(_get_progress([], []))
	AccountPage.follow(memory)
	_check("un compte vide n'enlève rien et n'écrit rien", _is_as_older(memory) and _read_file() == OLDER)
	var same := {"niveau": 1, "parcours": 1, "temps_cs": 2713, "boule": null, "jour": "2026-12-29"}
	var slow := TIME.merged({"temps_cs": 9000}, true)
	_say(_get_progress([same, TIME, slow, TIME.merged({"niveau": 2}, true)], [FEAT, {"nom": "mur", "niveau": 2, "jour": "2026-12-01"}]))
	_told.clear()
	AccountPage.follow(memory)
	for kept: GameMemory in [memory, GameMemory.new(_path)]:
		_check("ajoutés : trois meilleurs temps, chacun une fois, avec son jour et son Uravi", kept.best_times(1) == ([{"time_s": 20.0, "day": "2026-12-28", "ball": "agate"}, {"time_s": 27.13, "day": "2026-12-29"}, {"time_s": 31.5, "day": "2026-12-30"}] as Array[Dictionary]))
		_check("ajoutés : un niveau que le téléphone n'avait pas", kept.best_times(2).size() == 1)
		_check("ajoutés : le haut fait qui manquait ; celui d'ici garde son jour", kept.feats == (["arrivee", "mur", "minute"] as Array[String]) and kept.feat_info("minute") == {"level": 1, "day": "2026-12-28"} and kept.feat_info("mur") == {"level": 1, "day": "2026-12-30"})
		_check("l'Uravi choisi ici reste", kept.ball_id == "jaune")
	_check("ce qui vient de la page n'y retourne pas", _told.is_empty())


func _check_ball() -> void:
	var memory := _get_memory("")
	_sign_in(memory)
	_check("rien de choisi : aucun Uravi ne part", _told[0].boule == null)
	_say(_get_progress([], [], "agate"))
	AccountPage.follow(memory)
	_check("un Uravi que le joueur n'a pas ne vient pas", memory.ball_id == "rouge" and not memory.is_ball_chosen)
	_say(_get_progress([], [{"nom": "mur", "niveau": null, "jour": null}], "agate"))
	AccountPage.follow(memory)
	_check("rien de choisi : l'Uravi du compte vient, avec son haut fait", GameMemory.new(_path).ball_id == "agate" and GameMemory.new(_path).feat_info("mur") == {})
	memory.choose_ball("rouge")
	_say(_get_progress([], [], "agate"))
	AccountPage.follow(memory)
	_check("la rouge choisie ici reste, même après une relecture", memory.ball_id == "rouge" and GameMemory.new(_path).is_ball_chosen)


func _check_false_messages() -> void:
	var memory := _get_older()
	_sign_in(memory)
	var good := _get_progress([TIME], [FEAT])
	var texts: Array[String] = ["", "{", "null", "7", "[]", "{}", "{\"type\":3}", "{\"type\":\"inconnu\"}", "{\"type\":\"ferme\"}", JSON.stringify(good).left(90)]
	for change: Dictionary in [{"memoire": "_autre"}, {"memoire": null}, {"temps": null}, {"temps": {"1": 2}}, {"hauts_faits": "mur"}]:
		texts.append(JSON.stringify(good.merged(change, true)))
	var lines: Array = [null, 3, "x", [], {}]
	for change: Dictionary in [{"niveau": 0}, {"niveau": 1.5}, {"niveau": "1"}, {"niveau": 1e30}, {"parcours": 2}, {"parcours": null}, {"temps_cs": 0}, {"temps_cs": -5}, {"temps_cs": 1200.5}, {"temps_cs": 360001}, {"temps_cs": "2000"}, {"jour": null}, {"jour": "hier"}, {"jour": "2026-13-01"}, {"jour": "2026-12-28\n"}]:
		lines.append(TIME.merged(change, true))
	var feats: Array = [null, 3, "minute", {}, {"nom": "inconnu"}, {"nom": 7}]
	for change: Dictionary in [{"niveau": "1"}, {"niveau": -1}, {"jour": 5}, {"jour": "x"}]:
		feats.append(FEAT.merged(change, true))
	texts.append(JSON.stringify(_get_progress(lines, feats, "inconnue")))
	for change: Dictionary in [{"memoire": "/../autre"}, {"memoire": "_a/b"}, {"memoire": "_a\n"}, {"memoire": null}, {"joueur": "moi"}, {"joueur": {}}, {"joueur": {"pseudo": 5}}]:
		texts.append(JSON.stringify(_get_state().merged(change, true)))
	for text in texts:
		AccountPage.hear(text)
		_check("faux, ignoré : %s" % text.left(110).c_escape(), AccountPage.follow(memory) == memory and _is_as_older(memory) and _read_file() == OLDER and AccountPage.player == "Lou")
	AccountPage.hear(JSON.stringify(_get_progress(lines + [TIME.merged({"boule": "inconnue"}, true)], feats + [FEAT])))
	AccountPage.follow(memory)
	_check("parmi des lignes fausses, les bonnes entrent ; un Uravi inconnu laisse le temps sans Uravi", memory.best_times(1)[0] == {"time_s": 20.0, "day": "2026-12-28"} and "minute" in memory.feats)
	_say(GUEST)
	AccountPage.follow(memory)
	_write(OLDER)
	memory = GameMemory.new(_path)
	_say(good)
	AccountPage.follow(memory)
	_check("un invité ne reçoit la progression de personne", _is_as_older(memory))


func _check_second_account() -> void:
	var first := _get_older()
	_sign_in(first)
	_told.clear()
	_say(_get_state(_second))
	var second: GameMemory = AccountPage.follow(first)
	_check("second compte : une mémoire neuve, rien du premier", second != first and second.feats.is_empty() and second.best_times(1).is_empty())
	_check("second compte : ce qui part est à lui", _told.size() == 1 and _told[0].memoire == _second and _told[0].temps == [])
	_say(_get_progress([TIME], [FEAT]).merged({"memoire": _second}, true))
	AccountPage.follow(second)
	_check("second compte : il a son propre fichier", GameMemory.new(_get_second_path()).best_times(1).size() == 1)
	_check("second compte : le premier n'a pas bougé", _read_file() == OLDER and _is_as_older(first))
	_say(GUEST)
	_check("retour à l'invité : l'autre fichier", AccountPage.follow(second) != second and AccountPage.player == "")
	DirAccess.remove_absolute(_get_second_path())


## The messages wait for a ball at rest; what changes the island is made again behind the loading screen.
func _check_island() -> void:
	var home := _open(_get_older())
	await home.prepare()
	_told.clear()
	var asked: Array[String] = []
	home.screen_asked.connect(func(screen: String) -> void: asked.append(screen))
	_say(_get_state().merged({"apres": "monde"}, true))
	home.get_node("Boule").push(Vector2(0.0, -40.0))
	await _wait(3)
	_check("île : tant que la boule roule, rien n'est lu", AccountPage.has_news() and _told.is_empty())
	await _wait_until(func() -> bool: return not asked.is_empty())
	await _wait(5)
	_check("île : la boule arrêtée, la progression part et l'écran demandé s'ouvre une fois", _told.size() == 1 and asked == (["monde"] as Array[String]))
	_told.clear()
	for screen: String in AccountPage.SCREENS:
		_check("île : ouvrir « %s »" % screen, home.open_account(screen) and _told.pop_back() == {"type": "ouvrir", "ecran": screen})
	_say({"type": "ferme"})
	home.place = "atelier"
	_check("dans une feuille de l'île : rien ne s'ouvre", not home.open_account("amis") and _told.is_empty())
	home.place = ""
	await _wait(3)
	_check("la feuille de la page partie, l'île est la même", not AccountPage.has_news() and home.is_inside_tree())
	_say(_get_progress([TIME], []))
	await _wait_until(func() -> bool: return not AccountPage.has_news())
	_check("un temps de plus : la même île", not get_tree().root.has_node(LoadingPassage.NAME) and home.memory.best_times(1).size() == 3)
	_say(_get_progress([], [FEAT]))
	await _wait_until(func() -> bool: return get_tree().root.has_node(LoadingPassage.NAME))
	await _wait_until(func() -> bool: return not get_tree().root.has_node(LoadingPassage.NAME))
	var again := _find_home()
	_check("un haut fait de plus : l'île refaite derrière l'écran de chargement, avec la même mémoire", again != home and "minute" in again.memory.feats and again.memory.best_times(1).size() == 3)
	_told.clear()
	_say(_get_state())
	_say(_get_progress([TIME], [FEAT]))
	await _wait_until(func() -> bool: return not AccountPage.has_news())
	await _wait(5)
	_check("la page répète la même chose : l'île ne se refait pas", _find_home() == again and not get_tree().root.has_node(LoadingPassage.NAME))
	again.free()


## The mast: the memory is written, then all of it goes to the page.
func _check_finish() -> void:
	_told.clear()
	var game := GAME.instantiate()
	game.level_path = GameLoader.FIRST_LEVEL
	game.memory = _get_older()
	add_child(game)
	await _wait(3)
	game._time_s = 25.0
	game._end()
	_check("arrivée : la mémoire écrite, un seul message, avec le nouveau temps", _told.size() == 1 and _told[0].temps.size() == 3 and _told[0].temps[0].temps_cs == 2500 and _told[0].temps[0].boule == "jaune" and GameMemory.new(_path).best_times(1).size() == 3)
	_say(GUEST)
	AccountPage.follow(game.memory)
	_told.clear()
	AccountPage.tell_progress(game.memory)
	_check("un invité n'envoie rien", _told.is_empty())
	game.free()


func _open(memory: GameMemory) -> Home:
	_told.clear()
	var home: Home = HOME.instantiate()
	home.memory = memory
	add_child(home)
	return home


func _find_home() -> Home:
	return get_child(get_child_count() - 1)


func _sign_in(memory: GameMemory) -> void:
	_told.clear()
	_say(_get_state())
	AccountPage.follow(memory)


func _get_state(memory_name := "") -> Dictionary:
	return {"type": "etat", "joueur": {"pseudo": "Lou"}, "memoire": memory_name, "apres": null}


func _get_progress(times: Array, feats: Array, ball: Variant = null) -> Dictionary:
	return {"type": "progression", "memoire": "", "boule": ball, "temps": times, "hauts_faits": feats}


func _say(message: Dictionary) -> void:
	AccountPage.hear(JSON.stringify(message))


func _get_second_path() -> String:
	return AccountPage.MEMORY_PATH % _second


func _get_older() -> GameMemory:
	return _get_memory(OLDER)


func _get_memory(text: String) -> GameMemory:
	_write(text)
	return GameMemory.new(_path)


func _write(text: String) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read_file() -> String:
	return FileAccess.get_file_as_string(_path)


func _is_as_older(memory: GameMemory) -> bool:
	return memory.best_times(1) == ([{"time_s": 27.13, "day": "2026-12-29"}, {"time_s": 31.5, "day": "2026-12-30"}] as Array[Dictionary]) and memory.feats == (["arrivee", "mur"] as Array[String]) and memory.ball_id == "jaune" and memory.feat_info("mur") == {"level": 1, "day": "2026-12-30"} and memory.feat_info("arrivee") == {} and memory.is_touched("livre")


func _wait(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _wait_until(is_done: Callable) -> void:
	var began_ms := Time.get_ticks_msec()
	while not is_done.call() and Time.get_ticks_msec() - began_ms < LIMIT_MS:
		await get_tree().process_frame


func _check(what: String, is_right: bool) -> void:
	print("%s : %s" % ["oui" if is_right else "NON", what])
	if not is_right:
		_failures.append(what)
