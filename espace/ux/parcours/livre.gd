# The book of the feats, gone through with a finger in the real game: book, row, « Retour », « Retour ». Then the detail of a feat won before the version that keeps the day.
extends Node3D

var _home: Home
var _folder := ""


func _ready() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	GameScreen.density = 3.0
	var path := "user://livre.json"
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	for feat: String in Feats.ALL:
		if feat == "arrivee":
			memory.feats.append(feat)  # as an older version left it
		else:
			memory.add_feat(feat, 1)
	memory.add_time(1, 47.3)
	_home = load("res://accueil/accueil.tscn").instantiate()
	_home.memory = memory
	add_child(_home)
	await _wait(1.5)
	_say("île")
	await _touch(_home.get_zone("arbre").get_center())
	await _wait(1.5)
	_say("livre touché")
	var sheet: Node = _home._sheets["arbre"]
	await _open_row(sheet, "minute", true)
	await _wait(1.0)
	_say("ligne touchée")
	await _keep("2_detail")
	await _touch(sheet._back.get_global_rect().get_center())
	await _wait(1.0)
	_say("Retour")
	await _keep("3_liste_rendue")
	await _open_row(sheet, "arrivee", false)
	await _wait(1.0)
	_say("ligne d'un ancien haut fait touchée")
	await _keep("4_detail_ancien")
	await _touch(sheet._back.get_global_rect().get_center())
	await _wait(1.0)
	await _touch(sheet._back.get_global_rect().get_center())
	await _wait(1.5)
	_say("Retour, Retour")
	await _keep("5_ile")
	get_tree().quit(0)


func _open_row(sheet: Node, feat: String, is_kept: bool) -> void:
	for group: Dictionary in sheet._groups:
		for i: int in group.rows.size():
			if group.rows[i].feat == feat:
				var y: float = group.y + sheet._head_height + (i + 0.5) * sheet._row_height - sheet._scroll
				var at: Vector2 = sheet._rows.get_global_rect().position + Vector2(200.0, y)
				_send(at, true)
				await _wait(0.1)
				if is_kept:
					await _keep("1_ligne_appuyee")
				_send(at, false)
				return
	print("PAS TROUVÉ ", feat)


func _touch(at: Vector2) -> void:
	_send(at, true)
	await _wait(0.1)
	_send(at, false)


## at: in the units of the game.
func _send(at: Vector2, is_down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = get_window().get_final_transform() * at
	touch.pressed = is_down
	Input.parse_input_event(touch)


func _say(step: String) -> void:
	var sheet: Node = _home._sheets["arbre"]
	print("%s | feuille %s, étages %d, haut %.0f, défilement %.0f, retour %s" % [step, sheet.visible, sheet.depth, sheet.height, sheet._scroll, sheet._back.get_global_rect()])


func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout


func _keep(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_folder, name])
