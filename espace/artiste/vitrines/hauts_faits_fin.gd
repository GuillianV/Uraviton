# The end of a game that gives a feat: the real level at its mast, its real sheet, and the card of the feat. The name is invented.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/hauts_faits_fin.tscn 1.2 avant=METRES
extends "res://vitrines/vivant.gd"


func _ready() -> void:
	super()
	GameScreen.density = 3.0  # one phone with fine pixels, not a large screen
	var before_m := 3.0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("avant="):
			before_m = argument.get_slice("=", 1).to_float()
	var mast: Vector3 = _game.level.finish.place
	var nearest: LevelRoad.Slice = _road.slices[0]
	for slice in _road.slices:
		if slice.place.distance_squared_to(mast) < nearest.place.distance_squared_to(mast):
			nearest = slice
	_places = [nearest.at_m - before_m]
	_game.get_node("EcranJeu").hide()
	var sheet: Sheet = load("res://interface/feuille_fin.tscn").instantiate()
	add_child(sheet)
	sheet.show_result(41.3, 39.8)
	var over := CanvasLayer.new()
	add_child(over)
	var card := Control.new()
	card.set_script(load("res://vitrines/hauts_faits_fin_carte.gd"))
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(card)


func _write(_text: String) -> void:
	pass
