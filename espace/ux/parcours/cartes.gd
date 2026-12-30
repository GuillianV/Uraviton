# M163, a sketch: the cards of 1, 3 and 6 feats over the real end of a game. The numbers here are those of docs/ux/cartes_fin.md.
extends Node3D

const CASES := {"1": ["grand_vol"], "3": ["sans_chute", "minute", "arrivee"], "6": ["grand_vol", "mat_en_vol", "mur", "sans_chute", "minute", "arrivee"]}
const WORD := "Déverrouillé"  # the poste « textes » writes it in textes.json (M164)
const TOP := 26.0
const MARGIN := 18.0
const COLUMN_GAP := 12.0
# height, gap, medal radius, medal x, text x, title size, title step, word step, ball, ball margin
const NORMAL := {"height": 72.0, "gap": 8.0, "medal": 22.0, "medal_x": 36.0, "text_x": 70.0, "title": 20, "step": 21.0, "word": 17, "ball": 46.0, "side": 14.0}
const SMALL := {"height": 64.0, "gap": 6.0, "medal": 20.0, "medal_x": 34.0, "text_x": 65.0, "title": 17, "step": 18.0, "word": 17, "ball": 44.0, "side": 14.0}


class Card extends Control:
	var feat := ""
	var has_ball := true
	var look := {}
	var lines := PackedStringArray()

	func _ready() -> void:
		var end: float = look.side + (look.ball + 8.0 if has_ball else 0.0)
		lines = FeatCard.cut(Texts.read(Feats.ALL[feat].text), look.title, size.x - look.text_x - end)
		if has_ball:
			var picture := UraviPicture.new()
			add_child(picture)
			picture.size = Vector2.ONE * look.ball
			picture.position = Vector2(size.x - look.side - look.ball, (size.y - look.ball) / 2.0)
			picture.show_ball(Feats.ALL[feat].ball)
		for line in lines:
			print("  ", feat, " « ", line, " » ", snappedf(FeatCard._measure(line, look.title), 0.1), " sur ", size.x - look.text_x - end)

	func _draw() -> void:
		var plate := StyleBoxFlat.new()
		plate.bg_color = Style.PAPER
		plate.border_color = Style.INK
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(20)
		plate.corner_detail = 12
		draw_style_box(plate, Rect2(Vector2.ZERO, size))
		FeatIcons.draw(self, Feats.ALL[feat].icon, Vector2(look.medal_x, size.y / 2.0), look.medal)
		var font := TouchZone.FONT
		# The block: the word, then the title, its capitals centred in the card.
		var capital: float = 0.66
		var block: float = look.word * capital + lines.size() * look.step
		var y: float = (size.y - block) / 2.0 + look.word * capital
		draw_string(font, Vector2(look.text_x, y), WORD, HORIZONTAL_ALIGNMENT_LEFT, -1, look.word, Style.INK)
		for line in lines:
			y += look.step
			draw_string(font, Vector2(look.text_x, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, look.title, Style.INK)


func _ready() -> void:
	var folder := OS.get_cmdline_user_args()[0]
	GameScreen.density = float(OS.get_cmdline_user_args()[1])
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	game.memory = GameMemory.new("user://cartes.json")
	add_child(game)
	await _wait(0.5)
	game.memory.add_time(1, 38.2)
	game._is_running = true
	game._time_s = 33.4
	var ball: RigidBody3D = game.get_node("Bille")
	ball.go_to(game._finish.global_position + Vector3(0, 0.6, 3.0))
	await _wait(0.1)
	ball.linear_velocity = Vector3(0, 0, -6.0)
	await _wait(4.5)
	var sheet: CanvasLayer = game.get_node("Resultat")
	sheet.get_node("HautFait").hide()
	var screen := get_viewport().get_visible_rect().size
	print("fini ", game._is_finished, " écran ", screen, " feuille ", sheet.get_node("Papier").get_global_rect())
	var camera := get_viewport().get_camera_3d()
	print("bille ", camera.unproject_position(ball.global_position), " haut ", camera.unproject_position(ball.global_position + camera.global_basis.y * 0.5))
	for title: String in CASES:
		await _show(sheet, CASES[title], screen, folder + "/cartes_%s.png" % title, true)
	await _show(sheet, ["sans_chute"], screen, folder + "/cartes_sans.png", false)
	get_tree().quit(0)


func _show(sheet: CanvasLayer, feats: Array, screen: Vector2, path: String, has_ball: bool) -> void:
	var is_lying := GameScreen.is_lying()
	var look: Dictionary = SMALL if feats.size() > 4 and not is_lying else NORMAL
	var width := GameScreen.WIDTH - 2.0 * MARGIN
	var cards: Array[Card] = []
	for i in feats.size():
		var card := Card.new()
		card.feat = feats[i]
		card.look = look
		card.has_ball = has_ball
		card.size = Vector2(width, look.height)
		var column := i / 3 if is_lying else 0
		var row := i % 3 if is_lying else i
		var left := screen.x - MARGIN - width - column * (width + COLUMN_GAP) if is_lying else (screen.x - width) / 2.0
		card.position = Vector2(left, TOP + row * (look.height + look.gap))
		sheet.add_child(card)
		cards.append(card)
	print(path.get_file(), " ", cards[0].get_rect(), " à ", cards[-1].get_rect())
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	for card in cards:
		card.free()


func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout
