# The end of a game that gives a feat, second board: the real level at its mast, its real sheet, and what was won, without a word.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/hauts_faits_fin_2.tscn 1.2 garde=photos photo=FICHIER | garde=trophees [bille=or|rouge]
extends "res://vitrines/vivant.gd"

const PARTY_S := 0.55

var _mast: Node
var _trophy: Node3D


func _ready() -> void:
	super()
	GameScreen.density = 3.0
	var options := {"garde": "photos", "photo": "", "bille": "rouge", "avant": "3"}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	var at: Vector3 = _game.level.finish.place
	var nearest: LevelRoad.Slice = _road.slices[0]
	for slice in _road.slices:
		if slice.place.distance_squared_to(at) < nearest.place.distance_squared_to(at):
			nearest = slice
	_places = [nearest.at_m - float(options.avant)]
	_game.get_node("EcranJeu").hide()
	for node in _game.find_children("*", "", true, false):
		if node.has_method("celebrate"):
			_mast = node
	var sheet: Sheet = load("res://interface/feuille_fin.tscn").instantiate()
	add_child(sheet)
	sheet.show_result(41.3, 39.8)
	if options.garde == "photos":
		var over := CanvasLayer.new()
		add_child(over)
		var photo := Control.new()
		photo.set_script(load("res://vitrines/hauts_faits_fin_photo.gd"))
		photo.picture = ImageTexture.create_from_image(Image.load_from_file(options.photo))
		photo.set_anchors_preset(Control.PRESET_FULL_RECT)
		over.add_child(photo)
	else:
		_trophy = load("res://vitrines/hauts_faits_trophee.gd").make("objets/sapin", options.bille)
		_trophy.scale = Vector3.ONE * 2.5
		add_child(_trophy)


func _physics_process(delta: float) -> void:
	super(delta)
	if _trophy:
		var eye: Camera3D = _game.get_node("Camera")
		var right := eye.global_basis.x
		var ahead := Vector3.UP.cross(right).normalized()
		_trophy.position = _game.get_node("Bille").position + right * 1.75 + ahead * 1.0 + Vector3.DOWN * Level.BALL_RADIUS_M
		_trophy.rotation.y = eye.global_rotation.y + 0.4
	if _time_s > PARTY_S and _mast:
		_mast.celebrate()
		_mast = null


func _write(_text: String) -> void:
	pass
