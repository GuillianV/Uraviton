# Does a change of light keep the same picture? Nineteen fixed places, one PNG each. Run by espace/artiste/pareil.py on two copies of the game.
# The clock counts pictures, not seconds: wind and water are the same in both.
# pour=FOLDER: writes there NAME.png, and mesures_PART.txt. part=1: every third place, from the second one. lieux=NAME,NAME: only these.
extends "res://vitrines/ile.gd"

const WAIT := 6  # pictures between two places
## name -> metres, road, aside (1 right wall, -1 left wall), metres up, degrees the camera is late
const PLACES := {
	"depart": [4, 0, 0, 0, 0], "droite": [60, 0, 0, 0, 0], "mur_droit": [60, 0, 1, 0, 0], "mur_gauche": [120, 0, -1, 0, 25],
	"saut": [150, 0, 0, 1.6, 0], "bord_du_trou": [205, 0, 0.5, 0, 0], "au_dessus_du_trou": [226, 0, 0, 1.5, 0], "vol_haut": [300, 0, 0, 6.0, 0],
	"dalles": [300, 0, 0, 0, 0], "virage": [330, 0, -1, 0, -40], "terre": [380, 0, 0, 0, 0], "contre_jour": [400, 0, 0.4, 0, 150],
	"raccourci": [8, 1, 0, 0, 0], "raccourci_vol": [24, 1, 0, 3.0, 0], "arrivee": [432, 0, 0, 0, 0],
	"ombre_sur_mur": [60, 0, 1, 1.3, 0], "ombre_sur_mur_2": [90, 0, 1, 1.3, 40]}
const AFTER := ["pied_du_mat", "drapeau_en_bas"]

var _folder := ""
var _names := PLACES.keys() + AFTER
var _now := -1
var _part := 0
var _wanted: PackedStringArray  # empty: all. The others are waited for, so that the clock is the same


func _ready() -> void:
	_decor = "res://art/ile_vivante.tscn"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("pour="):
			_folder = argument.trim_prefix("pour=")
		if argument.begins_with("part="):
			_part = argument.trim_prefix("part=").to_int()
		if argument.begins_with("lieux="):
			_wanted = argument.trim_prefix("lieux=").split(",")
	_names = range(_part, _names.size(), 3).map(func(i: int) -> String: return _names[i])
	super()
	print("chemins : ", _game.level.find_children("Chemin*", "MeshInstance3D", true, false).size())


func _physics_process(_delta: float) -> void:
	pass


func _process(_delta: float) -> void:
	var picture := Engine.get_process_frames() - 18
	if picture < 0 or picture % WAIT:
		return
	if _now >= 0 and _is_wanted(_names[_now]):
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, _names[_now]])
		_note("%s %d %d" % [_names[_now], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	_now += 1
	if _now == _names.size():
		get_tree().quit()
		return
	if not _names.slice(_now).any(_is_wanted):
		get_tree().quit()
		return
	var name_: String = _names[_now]
	if not _is_wanted(name_):
		return
	_show(name_)


func _show(name_: String) -> void:
	if name_ in AFTER:
		_show_mast(name_ == AFTER[1])
	else:
		_show_place(PLACES[name_])


func _is_wanted(name_: String) -> bool:
	return _wanted.is_empty() or name_ in _wanted


func _show_place(at: Array) -> void:
	var road := _game.level.roads[at[1]] as LevelRoad
	var slice := road.slices[road.find_slice(at[0])]
	_put(road.get_place(at[0]) + slice.right * at[2] * (slice.half_m - Level.BALL_RADIUS_M) + Vector3.UP * (Level.BALL_RADIUS_M + at[3]), slice.get_heading() + deg_to_rad(at[4]))


func _show_mast(is_down: bool) -> void:
	var heading: float = _game.level.finish.heading
	_put(_game.level.finish.place + Vector3(0.0, 0.0, 0.8).rotated(Vector3.UP, heading), heading)
	if is_down:
		_game._finish.get_node("Modele/Drapeau").position.y = _game._finish.FLAG_DOWN_M


func _put(place: Vector3, heading: float) -> void:
	_game.get_node("Bille").go_to(place)
	_game.get_node("Camera").place_behind(heading)


func _note(line: String) -> void:
	var path := "%s/mesures_%d.txt" % [_folder, _part]
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	file.seek_end()
	file.store_line(line)
