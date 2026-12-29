# The home island: a tap on a place brings the camera and its sheet, a finger that slides rolls the ball. The ball that reaches an islet opens the sheet of its level: pushed there, or sent by « Jouer » or by a tap on the islet.
# The places come from the island (reperes.gd), the sheets and the buttons from interface/. How to use it: docs/developpeur/accueil.md.
class_name Home
extends Node3D

const ISLAND := preload("res://art/accueil/ile_accueil.tscn")
## By islet (HomePlaces.ISLETS).
const LEVELS := {"ilot": {"number": 1, "name": "Le jardin", "path": GameLoader.FIRST_LEVEL}}
const PLACES: Array[String] = ["ilot", "atelier", "arbre"]
const MOVE_S := 0.4  # the camera and the sheet, together
const ROLL_MPS := 7.0
const SHORTEST_ROLL_S := 1.2
const LONGEST_ROLL_S := 1.9
const SHORTEST_ARRIVAL_S := 0.5  # from the end of the bridge to the mast, for a ball that was pushed
const LONGEST_ARRIVAL_S := 0.9
const SMALLEST_TOUCH_PX := 64.0
const NAME_PX := Rect2(-75.0, -46.0, 150.0, 46.0)  # what a name covers, from the point just above its place
const MAST_TOP_M := 4.4
const FRAMES_BEFORE_LOADING := 2  # the island is on the screen first

static var _is_phone_noted := false  # once for each opening of the game, not at each return to the island

## What is kept on the phone. Give it before adding this scene, or else it is read here.
var memory: GameMemory
## With the level of the game that has just been left, or else a new one is made here. Before adding this scene too.
var loader: GameLoader
## The place whose sheet is open, or on its way. Empty on the island.
var place := ""

var _island: Node3D
var _places: HomePlaces
var _islet := ""  # the one of the chosen level
var _sheet: Sheet  # null while the ball still rolls to it
var _from_view := {}  # where the camera was when it began to move
var _since_s := 0.0  # it began to move
var _way_s := 0.0  # until the ball is on the islet: the camera follows it, then goes to the place with the sheet
var _frames := 0
var _finger := -1
var _pressed_at := Vector2.ZERO
var _finger_at := Vector2.ZERO
var _is_sliding := false

@onready var _camera: HomeCamera = $Camera
@onready var _ball: HomeBall = $Boule
@onready var _buttons: CanvasLayer = $AccueilBoutons
@onready var _sheets := {"ilot": $FeuilleNiveau, "atelier": $FeuilleAtelier, "arbre": $FeuilleArbre}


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
	_ball.arrived.connect(_arrive)
	_show_ball(memory.ball_id)
	_buttons.play_pressed.connect(func() -> void: _roll_to(_islet))
	_buttons.skip_pressed.connect(_skip)
	for name: String in _sheets:
		_sheets[name].back_pressed.connect(_go_back)
	$FeuilleNiveau.play_pressed.connect(func() -> void: _open_level.call_deferred())  # after the answer of the sheet to this tap
	$FeuilleAtelier.ball_shown.connect(_show_ball)
	$FeuilleAtelier.ball_chosen.connect(memory.choose_ball)
	_from_view = _camera.get_island_view(_get_height_px())
	_since_s = MOVE_S
	_show_home()
	_move_camera()


func _process(delta: float) -> void:
	_since_s += delta
	if place and not _sheet and _since_s >= _way_s - MOVE_S:
		_open_sheet()
	_move_camera()
	if not place:
		_write_names()
	_frames += 1
	if not _is_phone_noted and _frames >= FRAMES_BEFORE_LOADING:  # the page has given its size to the window
		_note_phone()
	if not loader.is_ready and _frames > FRAMES_BEFORE_LOADING and is_still():
		loader.do_step()


## The site only takes the names it knows: x is the scale (pixels of the screen in one of the game), y the density (pixels of the screen in one of the phone).
## largeur and hauteur are in pixels of the phone, unlike those of the traces, which are in pixels of the game.
func _note_phone() -> void:
	_is_phone_noted = true
	var scale := get_viewport().get_final_transform().get_scale().x
	var density := DisplayServer.screen_get_scale()
	var size := Vector2(get_window().size) / density
	Journal.note("pret", {"largeur": roundf(size.x), "hauteur": roundf(size.y), "x": snappedf(scale, 0.01), "y": snappedf(density, 0.01)})


## Nothing moves and no finger is down: the time to load without being seen.
func is_still() -> bool:
	return _finger == -1 and _ball.is_still() and _since_s >= maxf(_way_s, MOVE_S)


# --- The finger

func _unhandled_input(event: InputEvent) -> void:
	if place:
		_finger = -1
	elif event is InputEventScreenTouch and event.pressed and _finger == -1:
		_finger = event.index
		_pressed_at = event.position
		_finger_at = event.position
		_is_sliding = false
	elif event is InputEventScreenTouch and not event.pressed and event.index == _finger:
		_finger = -1
		var touched := find_place(event.position)
		if touched and not _is_sliding and not event.canceled:
			if touched in LEVELS:
				_roll_to(touched)
			else:
				_go_to(touched)
	elif event is InputEventScreenDrag and event.index == _finger:
		_is_sliding = _is_sliding or event.position.distance_to(_pressed_at) >= TouchZone.TAP_SLIP
		if _is_sliding:
			_ball.push(event.position - _finger_at)
			_finger_at = event.position


## The place under this point of the screen, its name included while it is written. Of two places, the one whose middle is nearer.
func find_place(at: Vector2) -> String:
	var found := ""
	var nearest := INF
	for name in PLACES:
		var zone := get_zone(name)
		var gap := at.distance_to(zone.get_center())
		if gap < nearest and (zone.has_point(at) or not memory.is_touched(name) and _get_name_zone(name).has_point(at)):
			nearest = gap
			found = name
	return found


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
	return Rect2(_get_name_point(name) + NAME_PX.position, NAME_PX.size)


func _get_name_point(name: String) -> Vector2:
	if name == "ilot":
		return _camera.unproject_position(_places.get_mast().origin + Vector3.UP * MAST_TOP_M)
	var box := _places.get_box(name)
	return _camera.unproject_position(_places.get_marker(name).global_transform * (box.get_center() + Vector3.UP * box.size.y / 2.0))


func _write_names() -> void:
	for name in PLACES:
		if not memory.is_touched(name):
			_buttons.show_place(name, _get_name_point(name), memory.stage)


# --- From one place to another

func _show_home() -> void:
	_buttons.show_home(LEVELS[_islet].name)
	_write_names()


## way_s: how long the ball rolls before the place is there.
func _go_to(name: String, way_s := 0.0) -> void:
	_buttons.close()
	_buttons.hide_place(name)
	memory.touch_place(name)
	place = name
	_start_move(way_s)


func _roll_to(islet: String) -> void:
	var way_s := clampf(_ball.get_way_m(islet) / ROLL_MPS, SHORTEST_ROLL_S, LONGEST_ROLL_S)
	_choose_islet(islet)
	_go_to(islet, way_s)
	_ball.roll_to_islet(islet, way_s)
	_buttons.show_skip()


## The finger pushed the ball over the bridge.
func _arrive(islet: String) -> void:
	var mps := _ball.speed.length()
	var way_s := clampf(2.0 * _ball.get_way_m(islet) / maxf(mps, 0.1), SHORTEST_ARRIVAL_S, LONGEST_ARRIVAL_S)
	_choose_islet(islet)
	_go_to(islet, way_s)
	_ball.roll_to_islet(islet, way_s, mps)


func _choose_islet(islet: String) -> void:
	_islet = islet
	if not loader or loader.level_path != LEVELS[islet].path:
		loader = GameLoader.new(LEVELS[islet].path)


func _skip() -> void:
	if not _sheet:
		_start_move(MOVE_S)
		_ball.roll_to_islet(_islet, MOVE_S)


func _go_back() -> void:
	_sheet.close()
	_sheet = null
	place = ""
	_show_ball(memory.ball_id)
	_ball.roll_back(MOVE_S)
	_start_move(0.0)
	_show_home()


func _open_sheet() -> void:
	_buttons.close()
	_sheet = _sheets[place]
	match place:
		_islet:
			_sheet.show_level(LEVELS[_islet].name, memory.best_times(LEVELS[_islet].number))
		"atelier":
			_sheet.show_balls(memory.balls, memory.ball_id)
		"arbre":
			_sheet.show_feats(memory.feats)


## On the grass and on the stand of the workshop; the others are on its shelf.
func _show_ball(id: String) -> void:
	_ball.look(id)
	_island.show_balls(memory.balls, id)


## The game takes the place of this scene. The loading screen only when there is something to wait for: the level, or its first picture.
func _open_level() -> void:
	var make := loader.take_game.bind(memory)
	if loader.was_shown:
		SceneSwap.replace(self, make.call())
	else:
		LoadingPassage.cross(self, LEVELS[_islet].name, memory.ball_id, loader, make)


# --- The camera

func _start_move(way_s: float) -> void:
	_from_view = _camera.get_view()
	_since_s = 0.0
	_way_s = way_s


func _move_camera() -> void:
	var from := _from_view
	if _way_s:
		from = HomeCamera.mix(from, _camera.get_roll_view(_places, _islet, _get_height_px()), smoothstep(0.0, _way_s, _since_s))
	var end_s := maxf(_way_s, MOVE_S)
	var share := smoothstep(end_s - MOVE_S, end_s, _since_s)
	if share == 0.0:
		_camera.use(from)
	else:
		_camera.use(HomeCamera.mix(from, _get_view(), share))


## Read at each frame: the screen may change its height when the phone hides its bars.
func _get_view() -> Dictionary:
	if place:
		return _camera.get_place_view(_places, place, _get_height_px(), _sheet.height)
	return _camera.get_island_view(_get_height_px())


func _get_height_px() -> float:
	return get_viewport().get_visible_rect().size.y
