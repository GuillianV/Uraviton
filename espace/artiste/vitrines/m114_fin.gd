# The end of a game that gives a feat: the real level at its mast, its real sheet, and the card with the medal and the sentence of the list.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/m114_fin.tscn 1.2 cas=0|1    MOTS: as for m114.gd
extends "res://vitrines/vivant.gd"

const BEFORE_M := 3.0
const ENDS := [
	{"feat": "level_53", "ball": "jaune", "time": 38.2, "record": 41.0},
	{"feat": "level_38", "ball": "", "time": 47.6, "record": 38.2},
]


func _ready() -> void:
	super()
	GameScreen.density = 2.0 if GameScreen.is_lying() else 3.0  # one phone with fine pixels, not a large screen
	var case: Dictionary = ENDS[0]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("cas="):
			case = ENDS[argument.get_slice("=", 1).to_int()]
	var mast: Vector3 = _game.level.finish.place
	var nearest: LevelRoad.Slice = _road.slices[0]
	for slice in _road.slices:
		if slice.place.distance_squared_to(mast) < nearest.place.distance_squared_to(mast):
			nearest = slice
	_places = [nearest.at_m - BEFORE_M]
	_game.get_node("EcranJeu").hide()
	var sheet: Sheet = load("res://interface/feuille_fin.tscn").instantiate()
	add_child(sheet)
	sheet.show_result(case.time, case.record)
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MOTS")))
	var text := ""
	for line: Dictionary in words.examples_level:
		if line.id == case.feat:
			text = line.text
	var over := CanvasLayer.new()
	add_child(over)
	var card := Control.new()
	card.set_script(load("res://vitrines/m114/carte.gd"))
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(card)
	card.show_feat(case.feat, text, case.ball, words.words.detail_ball)


func _write(_text: String) -> void:
	pass
