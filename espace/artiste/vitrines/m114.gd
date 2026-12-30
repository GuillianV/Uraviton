# The pictures of M114 over the real home island: the list of the feats and the detail of one. Taken and checked by espace/artiste/m114.py. Nothing of it is in the game.
# TAILLES=1080x1842 python espace/artiste/regarder.py DOSSIER res://vitrines/m114.tscn 0.9 vue=5|600|detail|icones [pas=0..4] [cas=0..3]
# MOTS: the path of docs/textes/hauts_faits.json, for the words.
# vue=600 and pas: 0 the list as it opens, 1 to 4 the way to TARGET, one picture for each moment. vue=compte: prints the gestures for each of the 600, and ends.
extends Node3D

const TARGET_LEVEL := "Les ruines"
const TARGET := "level_15"

var _words: Dictionary
var _finger := TouchZone.new()

@onready var _camera: HomeCamera = $Camera


func _ready() -> void:
	var options := {"vue": "5", "pas": "0", "cas": "0"}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	GameScreen.density = 2.0 if GameScreen.is_lying() else 3.0  # one phone with fine pixels, not a large screen
	_words = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("MOTS")))
	var home: Node3D = load("res://art/accueil/ile_accueil.tscn").instantiate()
	add_child(home)
	home.set_stage(1)
	home.show_balls(["jaune", "bleue", "galet"] as Array[String], "rouge")
	var places := HomePlaces.find_in(home)
	var flat := Vector2(0.0, 0.8)
	$Boule.position = places.put_on_ground(flat) + Vector3.UP * places.get_ball_radius(flat)
	var over := CanvasLayer.new()
	over.layer = 9
	add_child(over)
	_finger.set_script(load("res://vitrines/m114/doigt.gd"))
	_finger.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(_finger)
	var sheet: Sheet
	match options.vue:
		"detail":
			sheet = _add_sheet("detail")
			var case: Dictionary = _words.details[int(options.cas)]
			if int(options.pas) == 5:  # the end of the way: the one that was touched
				case = {"feat": TARGET, "level": TARGET_LEVEL, "day": _words.days[3], "best": "", "ball": ""}
			sheet.show_feat(case, _words)
		"icones":
			_draw_icons(over)
			return
		_:
			sheet = _add_sheet("liste")
			sheet.show_list(_words.list_5 if options.vue == "5" else _words.list_600, _words)
			if options.vue == "compte":
				print("ECRAN ", get_viewport().get_visible_rect().size, " vue ", sheet.get_view_height())
				for has_rail: bool in [true, false]:
					print("GESTES ", "avec" if has_rail else "sans", " ", sheet.count_gestures(has_rail))
				get_tree().quit()
				return
	_camera.use(_camera.get_place_view(places, "arbre", sheet.covered))
	await get_tree().create_timer(0.6).timeout
	if int(options.pas) > 0 and options.vue == "600":
		_show_step(sheet, int(options.pas))


func _add_sheet(name: String) -> Sheet:
	var sheet: Sheet = load("res://interface/feuille.tscn").instantiate()
	sheet.set_script(load("res://vitrines/m114/%s.gd" % name))
	add_child(sheet)
	return sheet


func _show_step(sheet: Sheet, step: int) -> void:
	var goal: int = sheet.find_group(TARGET_LEVEL)
	var place: Vector2 = sheet.get_place()
	var view: float = sheet.get_view_height()
	var start: float = sheet.groups[goal].y
	match step:
		1:
			_point(1, place + sheet.get_rail_point(0), place + sheet.get_rail_point(goal))
		2:
			sheet.held_group = goal
			sheet.go_to(start)
			_point(1, place + sheet.get_rail_point(goal))
		3:
			sheet.go_to(start)
			_point(2, place + Vector2(270.0, sheet.TOP + view - 70.0), place + Vector2(270.0, sheet.TOP + 70.0))
		4:
			sheet.go_to(start + sheet.get_stroke())
			sheet.held_feat = TARGET
			_point(3, place + sheet.get_row_point(goal, TARGET) + Vector2(90.0, 6.0))


func _point(number: int, at: Vector2, goes_to := Vector2.INF) -> void:
	_finger.number = number
	_finger.at = at
	_finger.goes_to = goes_to
	_finger.queue_redraw()


## All of them, large and as in the list: for us.
func _draw_icons(over: CanvasLayer) -> void:
	var board := TouchZone.new()
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	board.draw.connect(func() -> void:
		board.draw_rect(Rect2(Vector2.ZERO, board.size), TouchZone.CREAM)
		var kinds := FeatIcons.KINDS.keys()
		for i in kinds.size():
			var at := Vector2(58.0 + i % 3 * 122.0, 90.0 + i / 3 * 125.0)
			for part: Array in [[at, 40.0], [at + Vector2(62, 20), 16.0]]:
				board.draw_circle(part[0], part[1], TouchZone.YELLOW, true, -1.0, true)
				FeatIcons.draw_kind(board, kinds[i], part[0], part[1]))
	over.add_child(board)
