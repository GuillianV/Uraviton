# What the game and the page around it tell each other about the account: docs/developpeur/page/CONTRAT.md, parts 3, 4, 4 bis and 4 ter. The game speaks only to this page, never to Google nor to Supabase.
# Without an answer the player is a guest and nothing changes. What the page says waits in a list, unread, until the island has the time: nothing is read nor written while the ball rolls.
# A message that is not as in the contract is forgotten whole; in a list, only its wrong lines are.
extends Node

## The same message as the one that goes to the page, for the page of the tests.
signal told(message: Dictionary)

const SCREENS: Array[String] = ["amis", "liste_amis", "monde", "compte"]
const LISTS: Array[String] = ["amis", "monde"]
const RESULTS: Array[String] = ["lignes", "seul", "reseau", "panne"]
const COURSE := 1  # the only one of each level so far
const LARGEST := 360000  # of all the numbers: a time of one hour, as in the tables
const MEMORY_PATH := "user://memoire%s.json"
## Both ways, only for a page of the same site.
const PAGE_CODE := """window.uraviton_account ??= (() => {
	const account = {tell: null};
	addEventListener('message', event => {
		if (event.origin === location.origin && event.data?.compte) account.tell?.(JSON.stringify(event.data.compte));
	});
	return account;
})()"""
## Each tab has its own copy of the files, read when it opens: read again when the player comes back to it, for GameMemory to find what another tab wrote. Before the first change of all the browser has no folder yet, and the one of the tab would go.
const FILES_CODE := """document.addEventListener('visibilitychange', () => {
	if (!document.hidden && GodotFS._idbfs && !GodotFS._syncing) FS.syncfs(true, () => FS.mkdirTree('%s'));
})"""
const SEND_CODE := "window.parent.postMessage({compte: %s}, window.location.origin)"

## THE SWITCH of the friends: the page has their sheet online. Off: their three balls, their name and « Ajouter un ami » stay hidden even when the page answers, for they would open nothing.
var has_friends_sheet := true

## The name of the player. Empty for a guest.
var player := ""
## The page has answered: it can open its sheets.
var is_there := false
## What the page wants opened now that the player is signed in, one of SCREENS. The island takes it, once.
var asked_screen := ""
## Its sheet has just gone. The island takes it, once.
var has_closed := false
## Its answers to ask_list: {which, level, result, rows}, one of LISTS, one of RESULTS, and the rows as LevelCard wants them. The island takes them, once.
var lists: Array[Dictionary] = []

var _memory_name := ""  # the end of the name of the file
var _heard: Array[String] = []
var _memory_names := RegEx.create_from_string("\\A(_[0-9A-Za-z-]{1,40})?\\z")  # never the way to another folder
var _days := RegEx.create_from_string("\\A\\d{4}-(0[1-9]|1[0-2])-(0[1-9]|[12]\\d|3[01])\\z")
var _page: JavaScriptObject
var _listener: JavaScriptObject  # the page does not keep it alive


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(PAGE_CODE, true)
	JavaScriptBridge.eval(FILES_CODE % OS.get_user_data_dir())  # not global: it needs what only the engine sees
	_page = JavaScriptBridge.get_interface("uraviton_account")
	_listener = JavaScriptBridge.create_callback(func(texts: Array) -> void: hear(str(texts[0])))
	_page.tell = _listener


func tell(message: Dictionary) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(SEND_CODE % JSON.stringify(message), true)
	told.emit(message)


## Everything the phone keeps, for an account only. After each finish too.
func tell_progress(memory: GameMemory) -> void:
	if not player:
		return
	var times: Array[Dictionary] = []
	for level in memory.get_levels():
		for time in memory.best_times(level):
			times.append({"niveau": level, "parcours": COURSE, "temps_cs": GameMemory.get_cs(time), "boule": time.get("ball"), "jour": time.day})
	var feats: Array[Dictionary] = []
	for feat in memory.feats:
		var info := memory.feat_info(feat)
		feats.append({"nom": feat, "niveau": info.get("level"), "jour": info.get("day")})
	tell({"type": "progression", "memoire": _memory_name, "boule": memory.ball_id if memory.is_ball_chosen else null, "temps": times, "hauts_faits": feats})


## which: one of LISTS. The answer comes in lists, 20 s later at most.
func ask_list(which: String, level: int) -> void:
	tell({"type": "liste", "laquelle": which, "niveau": level, "parcours": COURSE})


## A message of the page, as JSON.
func hear(text: String) -> void:
	_heard.append(text)


func has_news() -> bool:
	return not _heard.is_empty()


## Reads all that was heard. Gives the memory to use from now on: this one, maybe with more in it, or that of another account.
func follow(memory: GameMemory) -> GameMemory:
	while _heard:
		var json := JSON.new()  # unlike JSON.parse_string, says nothing when the text is damaged
		if json.parse(_heard.pop_front()) or json.data is not Dictionary:
			continue
		var message: Dictionary = json.data
		match message.get("type"):
			"etat":
				memory = _take_state(message, memory)
			"progression":
				_take_progress(message, memory)
			"liste":
				_take_list(message)
			"ferme":
				has_closed = true
	return memory


func _take_state(state: Dictionary, memory: GameMemory) -> GameMemory:
	var who: Variant = state.get("joueur", false)
	var is_player: bool = who is Dictionary and who.get("pseudo") is String and who.pseudo
	var memory_name: Variant = state.get("memoire")
	if not (who == null or is_player) or memory_name is not String or not _memory_names.search(memory_name):
		return memory
	is_there = true
	var name: String = who.pseudo if is_player else ""
	if name != player:
		lists.clear()  # they are those of the player before
	player = name
	if memory_name != _memory_name:
		_memory_name = memory_name
		memory = GameMemory.new(MEMORY_PATH % memory_name)
	tell_progress(memory)
	var screen: Variant = state.get("apres")
	if screen is String and screen in SCREENS:
		asked_screen = screen
	return memory


func _take_progress(progress: Dictionary, memory: GameMemory) -> void:
	var lines: Variant = progress.get("temps")
	var feat_lines: Variant = progress.get("hauts_faits")
	if not player or progress.get("memoire") is not String or progress.memoire != _memory_name or lines is not Array or feat_lines is not Array:
		return
	var times: Array[Dictionary] = []
	for line: Variant in lines:
		if line is Dictionary and _is_whole(line.get("niveau")) and _is_whole(line.get("parcours")) and line.parcours == COURSE and _is_whole(line.get("temps_cs")) and _is_day(line.get("jour")):
			var time := {"level": int(line.niveau), "time_s": line.temps_cs / 100.0, "day": line.jour}
			if line.get("boule") is String and line.boule in Balls.NAMES:
				time.ball = line.boule
			times.append(time)
	var feats := {}
	for line: Variant in feat_lines:
		if line is Dictionary and line.get("nom") is String and line.nom in Feats.ALL and (line.get("niveau") == null or _is_whole(line.niveau)) and (line.get("jour") == null or _is_day(line.jour)):
			feats[line.nom] = {"level": int(line.niveau), "day": line.jour} if line.get("niveau") and line.get("jour") else {}
	var ball: Variant = progress.get("boule")
	memory.merge(times, feats, ball if ball is String else "")


func _take_list(list: Dictionary) -> void:
	var which: Variant = list.get("laquelle")
	var result: Variant = list.get("resultat")
	var lines: Variant = list.get("lignes")
	if which is not String or which not in LISTS or result is not String or result not in RESULTS or lines is not Array:
		return
	if not _is_whole(list.get("niveau")) or not _is_whole(list.get("parcours")) or list.parcours != COURSE:
		return
	var rows: Array[Dictionary] = []
	for line: Variant in lines:
		if line is Dictionary and _is_whole(line.get("rang")) and line.get("pseudo") is String and _is_whole(line.get("temps_cs")) and line.get("moi") is bool:
			var is_ball_known: bool = line.get("boule") is String and line.boule in Balls.NAMES
			rows.append({"rank": int(line.rang), "name": line.pseudo, "ball": line.boule if is_ball_known else null, "time_s": line.temps_cs / 100.0, "me": line.moi})
	lists.append({"which": which, "level": int(list.niveau), "result": result, "rows": rows})


## From 1 to LARGEST. JSON only knows floats.
func _is_whole(number: Variant) -> bool:
	return number is float and number >= 1.0 and number <= LARGEST and number == floorf(number)


func _is_day(day: Variant) -> bool:
	return day is String and _days.search(day) != null
