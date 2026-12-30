# The account, with a false page that answers as docs/developpeur/page/CONTRAT.md says: no answer changes nothing, what the account keeps is added, a false message is forgotten, a second account has its own file.
# That both sides check where a message comes from is only seen in a browser: espace/developpeur/navigateur_compte.py
# godot --headless --path jeu --fixed-fps 60 res://tests/compte.tscn
extends "res://tests/essai.gd"

const HOME := preload("res://accueil/accueil.tscn")
const GAME := preload("res://principal.tscn")
const BESIDE_FRIENDS := Vector2(2.4, 1.2)  # on the land at both stages, too near them for the ball
const LIMIT_MS := 20000
## As version 22 wrote it: what the user has on the phone.
const OLDER := "{\"ball\":\"jaune\",\"feat_infos\":{\"mur\":{\"day\":\"2026-12-30\",\"level\":1}},\"feats\":[\"arrivee\",\"mur\"],\"times\":{\"1\":[{\"day\":\"2026-12-29\",\"time_s\":27.13},{\"day\":\"2026-12-30\",\"time_s\":31.5}]},\"touched\":[\"livre\"]}"
const GUEST := {"type": "etat", "joueur": null, "memoire": "", "apres": null}
const TIME := {"niveau": 1, "parcours": 1, "temps_cs": 2000, "boule": "agate", "jour": "2026-12-28"}
const LINE := {"rang": 1, "pseudo": "Zoé", "boule": "agate", "temps_cs": 1812, "moi": false}
const ME := {"rang": 2, "pseudo": "Lou", "boule": null, "temps_cs": 2713, "moi": true}
const FEAT := {"nom": "minute", "niveau": 1, "jour": "2026-12-28"}

var _path := "user://compte_%d.json" % OS.get_process_id()
var _second := "_test%d" % OS.get_process_id()
var _told: Array[Dictionary] = []  # what the page has received


func _ready() -> void:
	AccountPage.told.connect(func(message: Dictionary) -> void: _told.append(message))
	await _check_silence()
	await _check_friends()
	await _check_card()
	await _check_card_without_time()
	_check_older_file()
	_check_added()
	_check_ball()
	_check_false_messages()
	_check_second_account()
	await _check_island()
	await _check_finish()
	for path: String in [_path, _get_second_path()]:
		DirAccess.remove_absolute(path)
	_quit()


func _check_silence() -> void:
	var memory := _get_older()
	var home := _open(memory)
	await home.prepare()
	var unready := _find_unready_letters()
	_check("chaque lettre d'un pseudo, et « … », est prête derrière l'écran de chargement %s" % unready, unready == "")
	await _wait(30)
	_check("sans réponse : l'île dit « pret » et rien d'autre", _told == ([{"type": "pret"}] as Array[Dictionary]))
	_check("sans réponse : aucune feuille de la page ne s'ouvre", not home.open_account("amis") and _told.size() == 1)
	home._buttons._open_sound(true)
	_check("sans réponse : pas de « Compte » derrière la roue", not home._buttons._account.visible)
	_check("sans réponse : même île, même mémoire, même fichier", home.is_inside_tree() and home.memory == memory and _read_file() == OLDER)
	_check("sans réponse : pas d'amis, ni image, ni nom, ni rien qui arrête la boule", not _has_friends(home) and not _has_friends_name(home) and _keeps_friends_place(home))
	AccountPage.tell_progress(memory)
	_check("sans réponse : la progression ne part pas", _told.size() == 1)
	home.free()


## Among those the font has.
func _find_unready_letters() -> String:
	var server := TextServerManager.get_primary_interface()
	var font := TouchZone.FONT.get_rids()[0]
	var size := LevelCard.TIME_SIZE
	var ready := Array(server.font_get_glyph_list(font, Vector2i(size, 0))).map(func(glyph: int) -> int: return glyph & 0xffffff)  # without its place between two pixels
	var unready := ""
	for code: int in range("À".unicode_at(0), "ÿ".unicode_at(0) + 1) + ["…".unicode_at(0)]:
		if char(code) not in "×÷" and TouchZone.FONT.has_char(code) and server.font_get_glyph_index(font, size, code, 0) not in ready:
			unready += char(code)
	return unready


## The page answers late, to a guest, while the ball is where the friends stand.
func _check_friends() -> void:
	var home := _open(_get_older())
	await home.prepare()
	var ball: HomeBall = home.get_node("Boule")
	ball._place = BESIDE_FRIENDS
	_say(GUEST)
	await _wait(10)
	_check("amis : la boule est à leur place, ils attendent", AccountPage.is_there and not _has_friends(home) and _keeps_friends_place(home))
	AccountPage.has_friends_sheet = false
	ball._place = Vector2.ZERO
	await _wait(3)
	_check("amis : réglage éteint, rien ne vient", not _has_friends(home) and not _has_friends_name(home))
	AccountPage.has_friends_sheet = true
	await _wait(3)
	_check("amis : la boule partie, ils sont là avec leur nom et l'arrêtent", _has_friends(home) and _has_friends_name(home) and not _keeps_friends_place(home))
	_told.clear()
	await _tap(home.get_zone("amis"))
	_check("amis : un appui demande leur feuille à la page, pour l'invité aussi, et l'île ne bouge pas", _told == ([{"type": "ouvrir", "ecran": "amis"}] as Array[Dictionary]) and home.place == "" and home.is_still())
	_check("amis : leur nom part au premier appui, pas eux", _has_friends(home) and not _has_friends_name(home) and home.memory.is_touched("amis"))
	home.free()
	var first_day := _open(_get_memory("{}"))
	await first_day.prepare()
	await _wait(3)
	_check("amis : rien le premier jour", not _has_friends_name(first_day) and _keeps_friends_place(first_day) and first_day.find_place(first_day.get_zone("amis").get_center()) == "")
	first_day.free()


## Open before the page answers, then in each of its states. « Jouer » stays where it is.
func _check_card() -> void:
	_forget_page()
	var home := _open(_get_older())
	await home.prepare()
	var card := home._card
	await _open_card(home)
	var play := card._main.get_global_rect()
	_check("carte sans réponse : la petite, sans onglets", card.visible and not card._is_tall and not card._tabs[1].visible)
	home._buttons._open_sound(true)
	_told.clear()
	_say(GUEST)
	await _wait(60)
	_check("réponse tardive : la carte et la roue restent ouvertes, les onglets viennent, « Jouer » ne bouge pas", home.place == "ilot" and card._is_tall and card._tab == LevelCard.Tab.YOU and home._buttons._sound.visible and card._main.get_global_rect().is_equal_approx(play))
	home._buttons._open_sound(true)
	await _tap(home._buttons._account.get_global_rect())
	_check("« Compte » demande sa feuille", _told.pop_back() == {"type": "ouvrir", "ecran": "compte"})
	for tab: LevelCard.Tab in Home.LISTS:
		await _tap(card._tabs[tab].get_global_rect())
		_check("invité : « Se connecter », aucune liste demandée", _has_state(card, tab, LevelCard.State.GUEST) and card._side_button.visible and _told.is_empty())
		await _tap(card._side_button.get_global_rect())
		_check("invité : la connexion revient à cet onglet", _told.pop_back() == {"type": "ouvrir", "ecran": ["liste_amis", "monde"][tab - 1]})
	_say(_get_state().merged({"apres": "liste_amis"}, true))
	await _wait(3)
	_check("connecté : la carte s'ouvre sur « Amis », en chargement, une seule demande", _has_state(card, LevelCard.Tab.FRIENDS, LevelCard.State.LOADING) and _get_asked() == (["amis"] as Array[String]))
	_check("la demande est celle du contrat", _told.pop_back() == {"type": "liste", "laquelle": "amis", "niveau": 1, "parcours": 1})
	_say(_get_list("amis", "lignes", [LINE]).merged({"niveau": 2}, true))
	for change: Dictionary in [{"laquelle": "toi"}, {"laquelle": null}, {"parcours": 2}, {"resultat": "autre"}, {"resultat": 3}, {"lignes": null}, {"niveau": "1"}]:
		_say(_get_list("amis", "lignes", [LINE]).merged(change, true))
	await _wait(3)
	_check("une réponse fausse, ou pour une autre carte, est oubliée", _has_state(card, LevelCard.Tab.FRIENDS, LevelCard.State.LOADING))
	_say(_get_list("amis", "lignes", [LINE, null, LINE.merged({"rang": 0}, true), LINE.merged({"moi": 1}, true), ME.merged({"boule": "inconnue"}, true)]))
	await _wait(3)
	_check("la liste se montre, sans ses lignes fausses", _has_state(card, LevelCard.Tab.FRIENDS, LevelCard.State.LIST) and card._rows[LevelCard.Tab.FRIENDS] == [{"rank": 1, "name": "Zoé", "ball": "agate", "time_s": 18.12, "me": false}, {"rank": 2, "name": "Lou", "ball": null, "time_s": 27.13, "me": true}])
	_told.clear()
	_say({"type": "ferme"})
	await _wait(3)
	_check("la feuille de la page partie : « Amis » redemandé une fois, la liste reste en attendant", _get_asked() == (["amis"] as Array[String]) and _has_state(card, LevelCard.Tab.FRIENDS, LevelCard.State.LIST))
	AccountPage.has_friends_sheet = false
	_say(_get_list("amis", "seul", [ME]))
	await _wait(3)
	_check("aucun ami, réglage éteint : ma ligne, pas « Ajouter un ami »", card._get_rows().size() == 1 and not card._side_button.visible)
	AccountPage.has_friends_sheet = true
	_say(_get_list("amis", "seul", [ME]))
	await _wait(3)
	_check("aucun ami, réglage allumé : ma ligne et « Ajouter un ami »", _has_state(card, LevelCard.Tab.FRIENDS, LevelCard.State.NO_FRIEND) and card._get_rows().size() == 1 and card._side_button.visible)
	await _tap(card._side_button.get_global_rect())
	_check("« Ajouter un ami » demande la feuille des amis", _told.pop_back() == {"type": "ouvrir", "ecran": "amis"})
	for result: String in ["reseau", "panne"]:
		_told.clear()
		await _tap(card._tabs[LevelCard.Tab.WORLD].get_global_rect())
		_check("« Monde » touché : chargement", _has_state(card, LevelCard.Tab.WORLD, LevelCard.State.LOADING) and _get_asked() == (["monde"] as Array[String]))
		_say(_get_list("monde", result, []))
		await _wait(3)
		_check("« Monde » : %s" % result, _has_state(card, LevelCard.Tab.WORLD, Home.LIST_STATES[result]))
	_told.clear()
	_say({"type": "ferme"})
	await _wait(3)
	_check("la feuille de la page partie, sur « Monde » : rien n'est redemandé", _told.is_empty())
	await _tap(card._tabs[LevelCard.Tab.WORLD].get_global_rect())
	_check("« Jouer » n'a jamais bougé", card._main.get_global_rect().is_equal_approx(play))
	var played: Array[bool] = []
	card.play_pressed.connect(func() -> void: played.append(true))
	home._is_leaving = true  # the level itself does not open here
	await _tap(card._main.get_global_rect())
	_check("« Jouer » répond pendant qu'une liste se fait attendre", played.size() == 1)
	home.free()


func _check_card_without_time() -> void:
	_forget_page()
	var home := _open(_get_memory("{}"))
	await home.prepare()
	_say(_get_state())
	await _wait(3)
	_told.clear()
	await _open_card(home)
	var play := home._card._main.get_global_rect()
	_check("sans temps : la petite carte, et les amis demandés", not home._card._is_tall and _get_asked() == (["amis"] as Array[String]))
	_say(_get_list("amis", "lignes", [LINE]))
	await _wait(60)
	_check("sans temps : la carte s'ouvre sur les amis qui en ont, « Jouer » ne bouge pas", home._card._is_tall and _has_state(home._card, LevelCard.Tab.FRIENDS, LevelCard.State.LIST) and home._card._main.get_global_rect().is_equal_approx(play))
	home._free_ball()
	_told.clear()
	_say(_get_list("amis", "lignes", [LINE]))
	await _wait(30)
	_check("réponse après le départ de la carte : oubliée", home.place == "" and _told.is_empty() and AccountPage.lists.is_empty())
	home.free()


## As before its first answer.
func _forget_page() -> void:
	AccountPage.is_there = false
	AccountPage.player = ""
	Accounts.are_shown = false


func _open_card(home: Home) -> void:
	home._roll_to("ilot")
	await _wait_until(func() -> bool: return home._sheet != null and home.is_still())
	await _wait(40)


func _has_state(card: LevelCard, tab: LevelCard.Tab, state: LevelCard.State) -> bool:
	return card.visible and card._tab == tab and card._get_state() == state


## The lists that the game has asked for.
func _get_asked() -> Array[String]:
	var asked: Array[String] = []
	for message in _told:
		if message.type == "liste":
			asked.append(message.laquelle)
	return asked


func _get_list(which: String, result: String, lines: Array) -> Dictionary:
	return {"type": "liste", "laquelle": which, "niveau": 1, "parcours": 1, "resultat": result, "lignes": lines}


## With a finger, in the middle of this place of the screen.
func _tap(place: Rect2) -> void:
	for is_pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = place.get_center()
		event.pressed = is_pressed
		Input.parse_input_event(event.xformed_by(get_window().get_final_transform()))
		await _wait(1)
	await _wait(3)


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
	_say(_get_list("amis", "lignes", [LINE]))
	_say(GUEST)
	_check("retour à l'invité : l'autre fichier", AccountPage.follow(second) != second and AccountPage.player == "")
	_check("retour à l'invité : aucune liste du joueur d'avant", AccountPage.lists.is_empty())
	DirAccess.remove_absolute(_get_second_path())


## The messages wait for a ball at rest; what changes the island is made again behind the loading screen.
func _check_island() -> void:
	var home := _open(_get_older())
	await home.prepare()
	_told.clear()
	_say(_get_state().merged({"apres": "monde"}, true))
	home.get_node("Boule").push(Vector2(0.0, -40.0))
	await _wait(3)
	_check("île : tant que la boule roule, rien n'est lu", AccountPage.has_news() and _told.is_empty())
	await _wait_until(func() -> bool: return home._sheet != null)
	await _wait(5)
	_check("île : la boule arrêtée, la progression part, puis la carte s'ouvre sur « Monde »", _told.size() == 2 and _told[0].type == "progression" and _get_asked() == (["monde"] as Array[String]) and _has_state(home._card, LevelCard.Tab.WORLD, LevelCard.State.LOADING))
	home._free_ball()
	home._ball._place = Vector2.ZERO  # off the islet, or else the card comes back
	_told.clear()
	_say(_get_state().merged({"apres": "compte"}, true))
	await _wait_until(func() -> bool: return not AccountPage.has_news())
	_check("île : après la connexion, « Compte » se redemande à la page", _told.pop_back() == {"type": "ouvrir", "ecran": "compte"})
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
