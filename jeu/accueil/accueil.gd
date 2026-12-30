# The home island: a tap on a place brings the camera and its sheet, a finger that slides rolls the ball. The ball that stops on an islet, or that « Jouer » or a tap sent there, opens the card of its level: the finger still pushes it, and the card goes.
# The places come from the island (reperes.gd), the sheets and the buttons from interface/. How to use it: docs/developpeur/accueil.md.
class_name Home
extends Node3D

const ISLAND := preload("res://art/accueil/ile_accueil.tscn")
## By islet (HomePlaces.ISLETS). name: its text.
const LEVELS := {"ilot": {"number": 1, "name": "level_garden", "path": GameLoader.FIRST_LEVEL}}
const PLACES: Array[String] = ["ilot", "atelier", "arbre", "amis"]  # arbre: the book of the feats. amis: three small balls, whose sheet is in the page around the game
## Under what name a place is kept in the memory once it was touched, when it is not its own. Those who touched the tree have not touched the book that took its place.
const TOUCHED_AS := {"arbre": "livre"}
## The lists that the page gives, by tab of the card, and what the card shows for each of its results.
const LISTS := {LevelCard.Tab.FRIENDS: "amis", LevelCard.Tab.WORLD: "monde"}
const LIST_STATES := {"lignes": LevelCard.State.LIST, "seul": LevelCard.State.NO_FRIEND, "reseau": LevelCard.State.NO_NETWORK, "panne": LevelCard.State.NO_ANSWER}
## The tabs that the page can ask for. Its other screens are its own sheets.
const TABS := {"liste_amis": LevelCard.Tab.FRIENDS, "monde": LevelCard.Tab.WORLD}
const MOVE_S := 0.4  # the camera and the sheet, together
const ROLL_MPS := 7.0
const SHORTEST_ROLL_S := 0.5  # the ball may already be on the islet
const LONGEST_ROLL_S := 1.9
const REST_S := 0.5  # a ball almost still on an islet opens its card
const REST_MPS := 0.5
const SMALLEST_TOUCH_PX := 64.0
const NAME_PX := Rect2(-75.0, -46.0, 150.0, 46.0)  # what a name covers, from the point just above its place
const FRIENDS_NAME_PX := Rect2(-45.0, -46.0, 90.0, 46.0)  # shorter, and beside the ball at rest, which is not a place
const FRAMES_TO_DRAW := 2
const FRAMES_BEFORE_LOADING := 2  # the island is on the screen first

static var _is_phone_noted := false  # once for each opening of the game, not at each return to the island

## What is kept on the phone. Give it before adding this scene, or else it is read here.
var memory: GameMemory
## With the level of the game that has just been left, or else a new one is made here. Before adding this scene too.
var loader: GameLoader
## The place whose sheet or card is open, or on its way. Empty on the island.
var place := ""

var _island: Node3D
var _places: HomePlaces
var _islet := ""  # the one of the chosen level
var _sheet: Sheet  # the card for an islet. Null while the ball still rolls to it
var _first_tab := LevelCard.Tab.YOU  # of the card that is on its way
var _listed: Array[LevelCard.Tab] = []  # whose rows the open card shows: they stay until the next ones
var _from_view := {}  # where the camera was when it began to move
var _since_s := 0.0  # it began to move
var _way_s := 0.0  # until the ball that was sent is on the islet
var _rest_s := 0.0  # since the ball is almost still on an islet
var _frames := 0
var _finger := -1
var _pressed_at := Vector2.ZERO
var _finger_at := Vector2.ZERO
var _to_window := Transform2D.IDENTITY  # when these two places were written
var _is_sliding := false
var _is_prepared := false
var _is_leaving := false

@onready var _camera: HomeCamera = $Camera
@onready var _ball: HomeBall = $Boule
@onready var _back: BackGesture = $GesteRetour
@onready var _buttons: CanvasLayer = $AccueilBoutons
@onready var _card: LevelCard = $FeuilleNiveau
@onready var _sheets := {"ilot": _card, "atelier": $FeuilleAtelier, "arbre": $FeuilleArbre}


func _ready() -> void:
	SceneSwap.put_journal_last(self)
	if not memory:
		memory = GameMemory.new()
	_island = ISLAND.instantiate()
	add_child(_island)
	_island.set_stage(memory.stage)
	_island.show_feats(memory.feats.size())
	_places = HomePlaces.find_in(_island)
	_choose_islet(HomePlaces.ISLETS[0])
	_ball.begin(_places)
	_show_ball(memory.ball_id)
	_buttons.play_pressed.connect(func() -> void: _roll_to(_islet))
	$FeuilleAtelier.back_pressed.connect(_go_back)
	$FeuilleArbre.back_pressed.connect(_go_back)
	_back.asked.connect(_close_down_to)
	_buttons.account_pressed.connect(open_account.bind("compte"))
	_card.tab_opened.connect(_ask_list)
	_card.sign_in_pressed.connect(func() -> void: open_account(TABS.find_key(_card._tab)))
	_card.add_friend_pressed.connect(open_account.bind("amis"))
	_card.play_pressed.connect(func() -> void: _open_level.call_deferred())  # after the answer of the sheet to this tap
	$FeuilleAtelier.ball_shown.connect(_show_ball)
	$FeuilleAtelier.ball_chosen.connect(memory.choose_ball)
	_from_view = _camera.get_island_view()
	_since_s = MOVE_S
	_show_home()
	_move_camera()
	if get_tree().current_scene == self:  # the opening of the game. Not in a test, nor when it comes back: the loading screen is already there
		LoadingPassage.cross.call_deferred(self, Texts.read(LEVELS[_islet].name), memory.ball_id, loader, func() -> Node: return _make_again() if _hear_page() else self)
	AccountPage.tell({"type": "pret"})


## Behind the loading screen: each sheet is filled and drawn once, so that none is when it opens. The friends and the tabs too: the page may answer later.
func prepare() -> void:
	Accounts.are_shown = true
	for name in PLACES:
		if name in _sheets and _is_unlocked(name):
			var sheet: Sheet = _sheets[name]
			_fill_sheet(name)
			await sheet.draw_ahead()
			sheet.put_away()
	_island.show_friends(true)
	for i in FRAMES_TO_DRAW:
		await get_tree().process_frame
	Accounts.are_shown = AccountPage.is_there
	_show_friends(_can_show_friends())
	_is_prepared = true


func _process(delta: float) -> void:
	_since_s += delta
	var islet := _ball.get_islet()
	_rest_s = _rest_s + delta if islet and _ball.speed.length() < REST_MPS else 0.0
	if not place and _finger == -1 and _rest_s >= REST_S:
		_choose_islet(islet)
		_go_to(islet)
	if place and not _sheet and _since_s >= _way_s - MOVE_S:
		_open_sheet()
	_back.follow(_get_depth())
	_move_camera()
	if _is_on_island():
		_write_names()
	_frames += 1
	if not _is_phone_noted and _frames >= FRAMES_BEFORE_LOADING:  # the page has given its size to the window
		_is_phone_noted = true
		GameScreen.note_phone()
	if not loader.is_ready and _frames > FRAMES_BEFORE_LOADING and is_still():
		loader.do_step()
	if _is_prepared and not _is_leaving and _is_on_island() and is_still():
		_follow_page()


## The whole island is shown and the finger pushes the ball: not in the sheet of the workshop, nor in the one of the book.
func _is_on_island() -> bool:
	return not place or place in LEVELS


## Nothing moves and no finger is down: the time to load without being seen.
func is_still() -> bool:
	return _finger == -1 and _ball.is_still() and _since_s >= maxf(_way_s, MOVE_S)


# --- The finger

func _unhandled_input(event: InputEvent) -> void:
	_follow_screen()
	if not _is_on_island():
		_finger = -1
	elif event is InputEventScreenTouch and event.pressed and _finger == -1:
		_finger = event.index
		_pressed_at = event.position
		_finger_at = event.position
		_is_sliding = false
	elif event is InputEventScreenTouch and not event.pressed and event.index == _finger:
		_finger = -1
		var touched := find_place(event.position)
		if _is_sliding or event.canceled:
			return
		if place and not _sheet:
			_skip()
		elif touched in LEVELS:
			_roll_to(touched)
		elif touched == "amis":
			_open_friends()
		elif touched:
			_go_to(touched)
	elif event is InputEventScreenDrag and event.index == _finger:
		_is_sliding = _is_sliding or event.position.distance_to(_pressed_at) >= TouchZone.TAP_SLIP
		if _is_sliding:
			_free_ball()
			_ball.push((event.position - _finger_at) * GameScreen.get_phone_scale())
			_finger_at = event.position


## The screen was folded or turned under the finger: the same place on the glass has other numbers, and that is not a gesture. As in bille.gd.
func _follow_screen() -> void:
	var to_window := get_window().get_final_transform()
	if to_window == _to_window:
		return
	var to_new := to_window.affine_inverse() * _to_window
	_pressed_at = to_new * _pressed_at
	_finger_at = to_new * _finger_at
	_to_window = to_window


## The place under this point of the screen, its name included while it is written. Of two places, the one whose middle is nearer.
func find_place(at: Vector2) -> String:
	var found := ""
	var nearest := INF
	for name in PLACES:
		if not _is_unlocked(name):
			continue
		var zone := get_zone(name)
		var gap := at.distance_to(zone.get_center())
		if gap < nearest and (zone.has_point(at) or _has_name(name) and _get_name_zone(name).has_point(at)):
			nearest = gap
			found = name
	return found


## Before the first finish, which is the first feat too, the workshop is empty and there is no book: they are not named and a touch opens nothing. Nor are the friends, there only once the page has answered.
func _is_unlocked(name: String) -> bool:
	return name in LEVELS or memory.stage > 0 and _places.is_there(name)


## Until it was touched. An islet has none.
func _has_name(name: String) -> bool:
	return name not in LEVELS and _is_unlocked(name) and not memory.is_touched(TOUCHED_AS.get(name, name))


## What the place covers on the screen, never too small for a thumb.
func get_zone(name: String) -> Rect2:
	var box := _places.get_box(name)
	var marker := _places.get_marker(name).global_transform
	var zone := Rect2(_camera.unproject_position(marker * box.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		zone = zone.expand(_camera.unproject_position(marker * box.get_endpoint(i)))
	var more := (Vector2.ONE * SMALLEST_TOUCH_PX - zone.size).maxf(0.0) / 2.0
	return zone.grow_individual(more.x, more.y, more.x, more.y)


func _get_name_zone(name: String) -> Rect2:
	var covered := FRIENDS_NAME_PX if name == "amis" else NAME_PX
	return Rect2(_get_name_point(name) + _buttons.get_name_shift(name) + covered.position, covered.size)


func _get_name_point(name: String) -> Vector2:
	return _camera.unproject_position(_places.get_name_point(name))


func _write_names() -> void:
	for name in PLACES:
		if _has_name(name):
			_buttons.show_place(name, _get_name_point(name))


# --- From one place to another

func _show_home() -> void:
	_buttons.show_home()
	_write_names()


## way_s: how long the ball rolls before the place is there.
func _go_to(name: String, way_s := 0.0) -> void:
	_close_sheet()
	_buttons.close()
	_buttons.hide_place(name)
	memory.touch_place(TOUCHED_AS.get(name, name))
	place = name
	_start_move(way_s)


## Nothing to do when its card is already open.
func _roll_to(islet: String) -> void:
	if islet == place:
		return
	var way_s := clampf(_ball.get_way_m(islet) / ROLL_MPS, SHORTEST_ROLL_S, LONGEST_ROLL_S)
	_choose_islet(islet)
	_go_to(islet, way_s)
	_ball.roll_to_islet(islet, way_s)


## The finger pushes the ball: its card goes, or the end of its way.
func _free_ball() -> void:
	_rest_s = 0.0
	if place:
		_close_sheet()
		place = ""
		_show_home()


func _choose_islet(islet: String) -> void:
	_islet = islet
	if not loader or loader.level_path != LEVELS[islet].path:
		loader = GameLoader.new(LEVELS[islet].path)


## The ball ends its way soon.
func _skip() -> void:
	_start_move(MOVE_S)
	_ball.roll_to_islet(_islet, MOVE_S)


func _go_back() -> void:
	_close_sheet()
	place = ""
	_show_ball(memory.ball_id)
	_start_move(0.0)
	_show_home()


## What the back gesture of the phone can close. The card of an islet is not: the finger is free, it is still the island.
func _get_depth() -> int:
	if _is_on_island():
		return 0
	return _sheet.depth if _sheet else 1


## The back gesture of the phone.
func _close_down_to(depth: int) -> void:
	for i in _get_depth() - depth:
		if _sheet:
			_sheet.go_back()
		else:  # the sheet was about to come
			_go_back()


func _close_sheet() -> void:
	_first_tab = LevelCard.Tab.YOU
	if _sheet:
		_sheet.close()
		_sheet = null


func _open_sheet() -> void:
	_sheet = _sheets[place]
	if place == _islet:
		_show_home()
		$AccueilBoutons/Jouer.hide()  # the one of the card takes its place
	_fill_sheet(place)
	if _sheet == _card and Accounts.are_shown:
		_card.show_tab(_first_tab)
		_begin_lists()


func _fill_sheet(name: String) -> void:
	match name:
		"atelier":
			$FeuilleAtelier.show_balls(memory.balls, memory.ball_id)
		"arbre":
			$FeuilleArbre.show_feats(memory, _get_level_names())
		_:
			_sheets[name].show_level(Texts.read(LEVELS[name].name), memory.best_times(LEVELS[name].number))


## By number, as in the memory.
func _get_level_names() -> Dictionary:
	var names := {}
	for level: Dictionary in LEVELS.values():
		names[level.number] = Texts.read(level.name)
	return names


## On the grass and on the stand of the workshop; the others are on its shelf.
func _show_ball(id: String) -> void:
	_ball.look(id)
	_island.show_balls(memory.balls, id)


# --- The page around the game, for the account

## For the buttons of the island: the page puts its sheet over the game. screen: one of AccountPage.SCREENS. False when nothing was asked: no page has answered (AccountPage.is_there), or this is not the island.
func open_account(screen: String) -> bool:
	if not AccountPage.is_there or _is_leaving or not _is_on_island():
		return false
	_finger = -1  # its end may be for the page
	AccountPage.tell({"type": "ouvrir", "ecran": screen})
	return true


## Their picture, their name and what stops the ball come together. All was made with the island.
func _show_friends(are_shown: bool) -> void:
	_places.has_friends = are_shown
	_island.show_friends(are_shown)


func _can_show_friends() -> bool:
	return AccountPage.is_there and AccountPage.has_friends_sheet


## The camera does not move: the page puts its sheet over the island, for a guest too.
func _open_friends() -> void:
	if open_account("amis"):
		memory.touch_place("amis")
		_buttons.hide_place("amis")


func _follow_page() -> void:
	var player := AccountPage.player
	var was_there := AccountPage.is_there
	if _hear_page():
		_is_leaving = true
		LoadingPassage.cross(self, Texts.read("loading"), memory.ball_id, loader, _make_again)
		return
	if _can_show_friends() and not _places.has_friends and _places.has_room_for_friends(_ball.get_place()):
		_show_friends(true)
	var screen: String = AccountPage.asked_screen
	var has_closed: bool = AccountPage.has_closed
	var lists: Array[Dictionary] = AccountPage.lists
	AccountPage.asked_screen = ""
	AccountPage.has_closed = false
	AccountPage.lists = []
	if screen in TABS and _sheet:
		_card.show_tab(TABS[screen])
	elif screen in TABS:
		_roll_to(_islet)
		_first_tab = TABS[screen]
	elif screen:
		open_account(screen)
	if not _sheet:  # what was asked for a card that has gone is forgotten
		return
	if AccountPage.player != player or not was_there and AccountPage.is_there:
		_begin_lists()
	elif screen in TABS or has_closed and _card._tab == LevelCard.Tab.FRIENDS:
		_ask_list(_card._tab)
	for list in lists:
		if list.level == LEVELS[place].number:
			_show_list(LISTS.find_key(list.which), LIST_STATES[list.result], list.rows)


## The card has just opened, or the player is another one. Without a time of the player, it opens on the friends if they have some.
func _begin_lists() -> void:
	_listed.clear()
	for tab: LevelCard.Tab in LISTS:
		_card.show_list(tab, LevelCard.State.LOADING if AccountPage.player else LevelCard.State.GUEST)
	if _card._tab in LISTS:
		_ask_list(_card._tab)
	if _card._tab != LevelCard.Tab.FRIENDS and not memory.best_times(LEVELS[place].number):
		_ask_list(LevelCard.Tab.FRIENDS)


## A guest has no list, and the card already says so.
func _ask_list(tab: LevelCard.Tab) -> void:
	if not AccountPage.player:
		return
	if tab not in _listed:
		_card.show_list(tab, LevelCard.State.LOADING)
	AccountPage.ask_list(LISTS[tab], LEVELS[place].number)


## Without the sheet of the friends, the player alone is a list of one: no « Ajouter un ami ».
func _show_list(tab: LevelCard.Tab, state: LevelCard.State, rows: Array) -> void:
	if state == LevelCard.State.NO_FRIEND and not AccountPage.has_friends_sheet:
		state = LevelCard.State.LIST
	_listed.erase(tab)
	if state in [LevelCard.State.LIST, LevelCard.State.NO_FRIEND]:
		_listed.append(tab)
	_card.show_list(tab, state, rows)


## True when the island, the book and the shelf are to be made again: another memory, or new feats.
func _hear_page() -> bool:
	if not AccountPage.has_news():
		return false
	var feat_count := memory.feats.size()
	var ball := memory.ball_id
	var heard: GameMemory = AccountPage.follow(memory)
	var is_other := heard != memory or heard.feats.size() != feat_count
	memory = heard
	Accounts.are_shown = AccountPage.is_there
	if not is_other:
		if memory.ball_id != ball:
			_show_ball(memory.ball_id)
		if _sheet:  # the card of the level is open: maybe with new times
			_fill_sheet(place)
	return is_other


func _make_again() -> Node:
	return loader.take_home(memory, null)


## The game takes the place of this scene, always behind the loading screen: its first picture is long, even the second time.
func _open_level() -> void:
	if _is_leaving:
		return
	_is_leaving = true
	LoadingPassage.cross(self, Texts.read(LEVELS[_islet].name), memory.ball_id, loader, loader.take_game.bind(memory))


# --- The camera

func _start_move(way_s: float) -> void:
	_from_view = _camera.get_view()
	_since_s = 0.0
	_way_s = way_s


## The view to reach is read at each frame: the screen may change its height when the phone hides its bars.
func _move_camera() -> void:
	var view := _camera.get_island_view() if _is_on_island() else _camera.get_place_view(_places, place, _sheet.covered)
	_camera.use(HomeCamera.mix(_from_view, view, smoothstep(0.0, MOVE_S, _since_s)))
