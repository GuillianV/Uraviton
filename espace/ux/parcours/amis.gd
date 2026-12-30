# M171, M175, M177, M178 and M182, a sketch: accounts, friends, and the records of a level in three lists, over the real island. Nothing here goes in the game. The numbers are those of docs/ux/comptes_amis.md.
extends Node3D

const HOME := preload("res://accueil/accueil.tscn")
const SHEET := preload("res://interface/feuille.tscn")
const CARD := preload("res://interface/carte_niveau.tscn")
const GROUP := Vector2(2.95, 1.2)  # the place of the small Uravis, x and z of the island
const SMALL_ONES := [["bleue", Vector2(-0.45, -0.1), 0.5], ["jaune", Vector2(0.47, -0.28), 0.42], ["ballon", Vector2(0.17, 0.56), 0.36]]
const FRIENDS := [["Anouk", "jaune"], ["Kiwi", "pasteque"], ["Lou", "galet"], ["Max64", "bleue"], ["Nino", "agate"], ["Sacha", "rouge"], ["Tornade", "ballon"], ["Zoé", "bleue"], ["Bao", "pasteque"], ["Ines", "jaune"], ["Tom", "agate"], ["Yuna", "rouge"]]
const KEYBOARD_UPRIGHT := 0.44  # of the screen, supposed
const KEYBOARD_LYING := 0.48


class Paper extends "res://interface/feuille.gd":
	var kind := ""
	var value := ""
	var mistake := ""
	var friends: Array = []
	var above := 0.0  # height above the keyboard
	const WRITTEN := ["code", "nom", "pseudo"]  # with the keyboard
	const LOW := {"compte": 160.0, "supprimer": 136.0, "invite": 194.0}  # what the low sheets hold, above their buttons

	func show_it() -> void:
		var tall: float = get_viewport().get_visible_rect().size.y
		above = tall
		if kind in WRITTEN:
			above = tall * (1.0 - (KEYBOARD_LYING if GameScreen.is_lying() else KEYBOARD_UPRIGHT))
			for button: Control in [_back, _main]:
				button.offset_top -= tall - above
				button.offset_bottom -= tall - above
		_back.drawing = TouchButton.Drawing.ARROW if kind in ["code", "pseudo"] else TouchButton.Drawing.ISLAND
		_back.visible = kind not in ["nom", "supprimer"]
		_main.text = {"amis": "Ajouter un ami", "code": "Ajouter", "nom": "C'est moi", "pseudo": "Changer", "compte": "", "invite": "", "supprimer": "Garder"}[kind]
		if kind == "nom":
			_main.offset_left = 20.0
			_main.offset_right = -20.0
		if kind in LOW:
			_main.visible = kind == "supprimer"
			_open(LOW[kind])
			if kind == "supprimer":
				_put_delete()
			return
		_open_full()
		if kind == "amis":
			var rows := Rows.new()
			rows.friends = friends
			rows.marked = value
			rows.step = _get_step()
			rows.clip_contents = true
			_paper.add_child(rows)
			rows.position = Vector2(0.0, TOP)
			rows.size = Vector2(GameScreen.WIDTH, _get_room())
			print("amis, ligne ", rows.step, " visibles ", rows.size.y / rows.step)

	## The safe choice stands where « Retour » was, the other one across, as large, on paper.
	func _put_delete() -> void:
		var half := (GameScreen.WIDTH - 2.0 * SIDE - 12.0) / 2.0
		var delete := TouchButton.new()
		delete.text = "Supprimer"
		delete.text_size = _main.text_size
		_paper.add_child(delete)
		delete.anchor_top = 1.0
		delete.anchor_bottom = 1.0
		for button: Control in [_main, delete]:
			button.anchor_left = 0.0
			button.anchor_right = 0.0
			button.offset_left = SIDE if button == _main else SIDE + half + 12.0
			button.offset_right = button.offset_left + half
			button.offset_top = _main.offset_top
			button.offset_bottom = _main.offset_bottom

	const TOP := 146.0
	const KEPT := "Tu gardes toute ta progression"
	const CODE := "WDJ 4HT"  # six signs, as docs/developpeur/multijoueur.md says

	func _get_room() -> float:
		return height - BUTTONS_HEIGHT - TOP

	## When some friends are hidden, the last row in view is cut in half: it tells that the list goes on.
	func _get_step() -> float:
		if friends.size() * Style.ROW_HEIGHT <= _get_room():
			return Style.ROW_HEIGHT
		return _get_room() / (roundf(_get_room() / Style.ROW_HEIGHT - 0.5) + 0.5)

	func _draw_content() -> void:
		var middle := _paper.size.x / 2.0
		if kind == "compte":
			_draw_wide("Ton pseudo", value, "crayon")
			var word := "Supprimer mon compte"
			var half := _paper._measure(word, 17) / 2.0
			_paper._write(word, Vector2(middle, 136.0), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			_paper.draw_rect(Rect2(middle - half, 147.0, 2.0 * half, 1.5), TouchZone.NIGHT)
			return
		if kind == "invite":  # a guest touched what asks for an account; value: the title
			_paper._write(value, Vector2(middle, TITLE_Y), TITLE_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			_paper._write(KEPT, Vector2(middle, 66.0), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			SignIn.draw_choice(_paper, 84.0, 210.0)
			var word := "Confidentialité"
			var end := _paper.size.x - SIDE
			var y := _back.position.y + 26.0
			_paper._write(word, Vector2(end, y), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
			_paper.draw_rect(Rect2(end - _paper._measure(word, 17), y + 11.0, _paper._measure(word, 17), 1.5), TouchZone.NIGHT)
			return
		if kind == "supprimer":
			_paper._write("Supprimer %s ?" % value, Vector2(middle, TITLE_Y), TITLE_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			var lines := ["Tout part, pour toujours :", "ton pseudo, ton code, tes amis,", "tes temps et tes hauts faits."]
			for i in lines.size():
				_paper._write(lines[i], Vector2(middle, 78.0 + i * 24.0), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			return
		if kind == "amis":
			_draw_wide("Copié" if value == "copie" else "Ton code", CODE, "coche" if value == "copie" else "copier")
			_paper.draw_rect(Rect2(0.0, TOP - 36.0, _paper.size.x, 36.0), Style.LINE)
			_paper._write("Tes amis", Vector2(SIDE, TOP - 18.0), 20)
			if friends:
				_paper._write(str(friends.size()), Vector2(_paper.size.x - SIDE, TOP - 18.0), 20, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				_paper._write("Personne pour l'instant", Vector2(middle, (TOP + height - BUTTONS_HEIGHT) / 2.0), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			return
		_paper._write("Le code de ton ami" if kind == "code" else "Ton pseudo", Vector2(middle, 24.0 if GameScreen.is_lying() else TITLE_Y), TITLE_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		var field := Rect2(20.0, 46.0 if GameScreen.is_lying() else 68.0, _paper.size.x - 40.0, 56.0 if GameScreen.is_lying() else 64.0)
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color.WHITE.lerp(TouchZone.CREAM, 0.35)
		plate.border_color = TouchZone.NIGHT
		plate.set_border_width_all(4 if mistake else 2)
		plate.set_corner_radius_all(14)
		plate.corner_detail = 12
		_paper.draw_style_box(plate, field)
		_paper._write(value, field.get_center(), 36, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		var end := field.get_center().x + _paper._measure(value, 36) / 2.0 + 4.0
		_paper.draw_rect(Rect2(end, field.get_center().y - 17.0, 2.5, 34.0), TouchZone.NIGHT)
		if mistake:
			var width := _paper._measure(mistake, 17) + 28.0
			var at := Vector2(middle - width / 2.0 + 10.0, field.end.y + (20.0 if GameScreen.is_lying() else 24.0))
			_paper.draw_circle(at, 10.0, TouchZone.NIGHT, true, -1.0, true)
			for way: Vector2 in [Vector2(4, 4), Vector2(4, -4)]:
				_paper.draw_line(at - way, at + way, TouchZone.CREAM, 2.5, true)
			_paper._write(mistake, at + Vector2(18.0, 0.0), 17)

	## A word above, and a plate that is all button: a tap copies the code, or changes the name.
	func _draw_wide(title: String, text: String, drawing: String) -> void:
		var middle := _paper.size.x / 2.0
		_paper._write(title, Vector2(middle, 23.0), 20, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		var wide := _paper._measure(text, 36)
		var plate := Rect2(middle - (wide + 86.0) / 2.0, 42.0, wide + 86.0, 56.0)
		_paper._draw_plate(plate, TouchZone.CREAM, 28.0, TouchZone.NIGHT)
		_paper._write(text, Vector2(plate.position.x + 24.0, plate.get_center().y), 36)
		var icon := Vector2(plate.end.x - 34.0, plate.get_center().y)
		if drawing == "coche":
			_paper.draw_polyline(PackedVector2Array([icon + Vector2(-10, 0), icon + Vector2(-3, 8), icon + Vector2(11, -8)]), TouchZone.NIGHT, TouchButton.STROKE, true)
			return
		if drawing == "crayon":
			var pen := Transform2D(PI / 4.0, icon + Vector2(1, -1))
			_paper.draw_polyline(pen * PackedVector2Array([Vector2(-4.5, 8), Vector2(-4.5, -13), Vector2(4.5, -13), Vector2(4.5, 8), Vector2(0, 15), Vector2(-4.5, 8), Vector2(4.5, 8)]), TouchZone.NIGHT, 3.0, true)
			return
		for corner: Vector2 in [Vector2(-4, -12), Vector2(-11, -6)]:  # two sheets, the front one hides the other
			var sheet := StyleBoxFlat.new()
			sheet.bg_color = TouchZone.CREAM
			sheet.border_color = TouchZone.NIGHT
			sheet.set_border_width_all(3)
			sheet.set_corner_radius_all(5)
			sheet.corner_detail = 8
			_paper.draw_style_box(sheet, Rect2(icon + corner, Vector2(16, 19)))


class Rows extends TouchZone:
	const REMOVE := Vector2(96.0, 40.0)
	var friends: Array = []
	var marked := ""  # its name was tapped
	var step := 0.0

	func _ready() -> void:
		for i in friends.size():
			var picture := UraviPicture.new()
			add_child(picture)
			picture.size = Vector2.ONE * 36.0
			picture.position = Vector2(20.0, i * step + (step - 36.0) / 2.0)
			picture.show_ball(friends[i][1])

	func _draw() -> void:
		for i in friends.size():
			var y := i * step
			if i:
				draw_rect(Rect2(70.0, y, size.x - 70.0, 1.0), Style.LINE)
			if marked == friends[i][0]:
				draw_rect(Rect2(0.0, y, size.x, step + 1.0), Style.LINE)
				var remove := Rect2(Vector2(size.x - 20.0 - REMOVE.x, y + (step - REMOVE.y) / 2.0), REMOVE)
				_draw_plate(remove, TouchZone.CREAM, REMOVE.y / 2.0, TouchZone.NIGHT)
				_write("Retirer", remove.get_center(), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			_write(friends[i][0], Vector2(70.0, y + step / 2.0), 17)
		if friends.size() * step > size.y + 1.0:
			draw_rect(Rect2(0.0, size.y - 1.0, size.x, 1.0), TouchZone.SAND)


class Card extends "res://interface/carte_niveau.gd":
	const TABS := ["Toi", "Amis", "Monde"]
	const TAB := Vector2(114.0, 48.0)
	const TABS_AT := Vector2(12.0, 5.0)
	const ROWS_TOP := 57.0
	const ROW := 31.0
	const TALL := 240.0
	var tab := 0
	var rows: Array = []  # [rank, ball, name or day, time, is it the player]
	var alone := false
	var guest := ""  # what a guest reads instead of the rows
	var _pictures: Array = []

	func show_level(level_name: String, _times_too: Array[Dictionary]) -> void:
		_level_name = level_name
		_open(TALL + BOTTOM_GAP - BUTTONS_HEIGHT, 0.0)

	func show_tab(index: int, content: Array, is_alone := false) -> void:
		tab = index
		rows = content
		alone = is_alone
		for picture in _pictures:
			picture.queue_free()
		_pictures.clear()
		for i in rows.size():
			var picture := UraviPicture.new()
			_paper.add_child(picture)
			picture.size = Vector2.ONE * 26.0
			picture.position = Vector2(_get_picture_x(), ROWS_TOP + i * ROW + 2.5)
			if rows[i][1]:
				picture.show_ball(rows[i][1])
			else:
				picture.hide()
			_pictures.append(picture)
		_paper.queue_redraw()

	func _get_rank_width(rank: String) -> float:
		return maxf(20.0, _paper._measure(rank, RANK_SIZE) + 12.0)

	func show_guest(index: int, line: String) -> void:
		guest = line
		show_tab(index, [])

	func _get_picture_x() -> float:
		return LEFT + rows.map(func(row: Array) -> float: return _get_rank_width(row[0])).max() + 8.0

	func _draw_paper() -> void:
		_paper._draw_plate(Rect2(Vector2.ZERO, _paper.size), TouchZone.CREAM, RADIUS, TouchZone.NIGHT)
		_paper._write(_level_name, Vector2(LEFT, TALL - 52.0), NAME_SIZE)
		for i in 3:
			var middle := TABS_AT + Vector2((i + 0.5) * TAB.x, TAB.y / 2.0)
			_paper._write(TABS[i], middle, 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		_paper.draw_rect(Rect2(TABS_AT.x + 6.0, TABS_AT.y + 39.0, 3.0 * TAB.x - 12.0, 1.0), TouchZone.SAND)
		var wide := _paper._measure(TABS[tab], 17) + 12.0
		_paper._draw_plate(Rect2(TABS_AT.x + (tab + 0.5) * TAB.x - wide / 2.0, TABS_AT.y + 36.0, wide, 4.0), TouchZone.NIGHT, 2.0)
		for i in rows.size():
			var row: Array = rows[i]
			var y := ROWS_TOP + (i + 0.5) * ROW
			if row[4]:
				_paper._draw_plate(Rect2(10.0, y - ROW / 2.0, _paper.size.x - 20.0, ROW), Style.LINE, 12.0)
			if i == 1 and row[0] != "2":  # people are missing between the first and the next
				_paper.draw_rect(Rect2(LEFT, y - ROW / 2.0, _paper.size.x - 2.0 * LEFT, 1.0), TouchZone.SAND)
			var width := _get_rank_width(row[0])
			_paper._draw_plate(Rect2(LEFT, y - 10.0, width, 20.0), TouchZone.YELLOW if row[0] == "1" else TouchZone.SAND, 10.0)
			_paper._write(row[0], Vector2(LEFT + width / 2.0, y), RANK_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
			if not row[1]:  # an old record: the game did not keep its Uravi
				_paper.draw_circle(Vector2(_get_picture_x() + 13.0, y), 11.5, Style.RAIL_DOT, false, 2.0, true)
			_paper._write(row[2], Vector2(_get_picture_x() + 34.0, y), 17)
			_paper._write(row[3], Vector2(_paper.size.x - LEFT, y), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
		if guest:
			_paper._write(guest, Vector2(_paper.size.x / 2.0, ROWS_TOP + ROW / 2.0), 17, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		if alone or guest:
			var add := Rect2(LEFT, ROWS_TOP + ROW + 7.0, _paper.size.x - 2.0 * LEFT, 48.0)
			_paper._draw_plate(add, TouchZone.CREAM, 24.0, TouchZone.NIGHT)
			_paper._write("Se connecter" if guest else "Ajouter un ami", add.get_center(), 20, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)


# The name of the group of Uravis, written as the game writes those of the other places.
class FriendsName extends PlaceNames:
	var at := Vector2.ZERO

	func _draw() -> void:
		_draw_name("Tes amis", at)


# The keyboard belongs to the phone: grey, only here to hide what it hides.
class Keyboard extends Control:
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("d3d6dc"))
		var lines := ["AZERTYUIOP", "QSDFGHJKLM", "⇧WXCVBN'⌫", "      "]
		var step := (size.y - 16.0) / 4.0
		var wide := minf(size.x, 860.0) / 10.0
		for i in 3:
			var line: String = lines[i]
			var left := (size.x - wide * line.length()) / 2.0
			for j in line.length():
				_key(Rect2(left + j * wide, 8.0 + i * step, wide, step), line[j] if line[j] not in "⇧⌫" else "")
		_key(Rect2(size.x / 2.0 - wide * 2.5, 8.0 + 3.0 * step, wide * 5.0, step), "")

	func _key(room: Rect2, letter: String) -> void:
		var plate := StyleBoxFlat.new()
		plate.bg_color = Color.WHITE
		plate.set_corner_radius_all(6)
		draw_style_box(plate, room.grow_individual(-3.0, -5.0, -3.0, -5.0))
		var font := ThemeDB.fallback_font
		draw_string(font, room.get_center() + Vector2(-room.size.x / 2.0, 7.0), letter, HORIZONTAL_ALIGNMENT_CENTER, room.size.x, 20, Color("30343b"))


# The first screen: the box to tick and the button of Google on one paper, « Confidentialité » in the corner.
# google.png is the dark pill of Google at 4.8 times its size of 40: its own G (signin-assets.zip), Google Sans Medium 14, 12 before the G, 10 after it, 12 at the end.
class SignIn extends TouchZone:
	const GOOGLE_HEIGHT := 64.0
	const BOX := 28.0
	static var button: Texture2D

	func _draw() -> void:
		_draw_plate(Rect2(Vector2.ZERO, size), CREAM, 26.0, NIGHT)
		draw_choice(self, 0.0, size.y - 12.0)
		print("connexion ", get_global_rect())

	## The box, then the button that needs it, from top to bottom on this paper.
	static func draw_choice(on: TouchZone, top: float, bottom: float) -> void:
		var wide := GOOGLE_HEIGHT * button.get_width() / button.get_height()
		var google := Rect2((on.size.x - wide) / 2.0, bottom - GOOGLE_HEIGHT, wide, GOOGLE_HEIGHT)
		on.draw_texture_rect(button, google, false)
		var middle := (top + google.position.y + 2.0) / 2.0
		var box := StyleBoxFlat.new()
		box.bg_color = Color.WHITE.lerp(CREAM, 0.35)
		box.border_color = NIGHT
		box.set_border_width_all(2)
		box.set_corner_radius_all(7)
		box.corner_detail = 8
		var left := google.position.x + 14.0
		on.draw_style_box(box, Rect2(left, middle - BOX / 2.0, BOX, BOX))
		on._write("15 ans ou plus,", Vector2(left + BOX + 14.0, middle - 11.0), 17)
		on._write("ou un parent est d'accord", Vector2(left + BOX + 14.0, middle + 11.0), 17)


class Privacy extends PlaceNames:
	func _draw() -> void:
		var wide := _measure("Confidentialité", NAME_SIZE)
		var at := Vector2(size.x - 16.0 - wide / 2.0, 46.0)
		draw_line(at + Vector2(-wide / 2.0 - 1.5, 2.0), at + Vector2(wide / 2.0 + 1.5, 2.0), TouchZone.NIGHT, 5.0)
		_draw_name("Confidentialité", at)
		draw_line(at + Vector2(-wide / 2.0, 2.0), at + Vector2(wide / 2.0, 2.0), TouchZone.CREAM, 2.0)


# What the game is, above the choices: its name, then two lines at most. The words are not written yet: bars hold their place.
class Presentation extends PlaceNames:
	const LINES := [310.0, 240.0]
	var kept := ""  # for who already has records, instead of the lines

	func _draw() -> void:
		var middle := size.x - GameScreen.WIDTH / 2.0 if GameScreen.is_lying() else size.x / 2.0
		var top := 82.0 if GameScreen.is_lying() else 46.0  # upright, above the flag, 112 from the top
		_put("Uraviton", Vector2(middle, top + 18.0), 28)
		if kept:
			_put(kept, Vector2(middle, top + 50.0), 17)
			return
		for i in LINES.size():
			var plate := StyleBoxFlat.new()
			plate.bg_color = TouchZone.CREAM
			plate.border_color = TouchZone.NIGHT
			plate.set_border_width_all(2)
			plate.set_corner_radius_all(8)
			draw_style_box(plate, Rect2(middle - LINES[i] / 2.0, top + 42.0 + i * 24.0, LINES[i], 16.0))

	func _put(text: String, at: Vector2, text_size: int) -> void:
		var left := at + Vector2(-_measure(text, text_size) / 2.0, (FONT.get_ascent(text_size) - FONT.get_descent(text_size)) / 2.0)
		draw_string_outline(FONT, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, NAME_EDGE, TouchZone.NIGHT)
		draw_string(FONT, left, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, TouchZone.CREAM)


# Under « Son », once the wheel is open: the same button, with a head and shoulders.
class Account extends TouchButton:
	func _draw_drawing(middle: Vector2, ink: Color) -> void:
		draw_circle(middle + Vector2(0, -6), 5.5, ink, false, STROKE, true)
		draw_arc(middle + Vector2(0, 13), 10.5, PI, TAU, 20, ink, STROKE, true)


var _folder := ""
var _home: Node3D


func _ready() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	GameScreen.density = float(OS.get_cmdline_user_args()[1])
	await _wait(0.3)
	print("écran ", get_viewport().get_visible_rect().size, " couché ", GameScreen.is_lying())
	# The very first time: nothing is unlocked.
	await _open_home(false)
	var hidden := await _show_first_page("connexion")
	var play: Control = _home.get_node("AccueilBoutons/Jouer")
	play.hide()
	await _show_paper("nom", "Bilou")
	for one: Control in hidden:
		one.show()
	play.show()
	play.text = "Jouer"
	_home._roll_to("ilot")
	await _wait(4.0)
	await _take("neuf")
	# Later: one level done, the workshop and the book are there.
	await _open_home(true)  # who played before the accounts existed: the island as he left it
	_put_friends().hide()
	await _show_first_page("connexion_records", "Tu gardes toute ta progression")
	await _open_home(true)
	var name_at := _put_friends()
	await _wait(0.3)
	await _take("ile")
	name_at.hide()
	_home.set_process(false)
	_home._close_sheet()
	_home._buttons.close()
	_look_at_friends()
	await _show_paper("amis", "", "", FRIENDS)
	await _show_paper("amis", "", "", [], "amis_vide")
	await _show_paper("amis", "copie", "", FRIENDS, "copie")
	await _show_paper("amis", "Lou", "", FRIENDS, "retirer")
	await _show_paper("code", "KRT 7PN")
	await _show_paper("code", "KRT 7PM", "Aucun joueur avec ce code", [], "code_inconnu")
	_look_at_friends(Paper.LOW.invite + Paper.BUTTONS_GAP + Paper.BUTTONS_HEIGHT)
	await _show_paper("invite", "Retrouve tes amis", "", [], "invite_amis")
	await _open_home(true)
	_put_friends().hide()
	var card := CARD.instantiate()
	card.set_script(Card)
	_home.add_child(card)
	_home._sheets.ilot = card
	_home._roll_to("ilot")
	await _wait(4.0)
	card.show_tab(0, [["1", "rouge", "Aujourd'hui", TimeDigits.write(21.34), false], ["2", "jaune", "Hier", TimeDigits.write(22.8), false], ["3", "", "28 décembre", TimeDigits.write(25.12), false]])
	print("carte ", card._paper.get_global_rect(), " jouer ", card._main.get_global_rect())
	await _take("carte_toi")
	card.show_tab(1, [["1", "agate", "Nino", TimeDigits.write(19.87), false], ["4", "ballon", "Tornade", TimeDigits.write(21.02), false], ["5", "rouge", "Toi", TimeDigits.write(21.34), true]])
	await _take("carte_amis")
	card.show_tab(2, [["1", "galet", "Filou", TimeDigits.write(16.02), false], ["1 203", "bleue", "Comète", TimeDigits.write(21.25), false], ["1 204", "rouge", "Toi", TimeDigits.write(21.34), true]])
	await _take("carte_monde")
	card.show_tab(1, [["1", "rouge", "Toi", TimeDigits.write(21.34), true]], true)
	await _take("carte_seul")
	card.alone = false
	card.show_guest(1, "Compare tes temps avec tes amis")
	await _take("carte_invite_amis")
	card.show_guest(2, "Compare tes temps avec tout le monde")
	await _take("carte_invite_monde")
	# The name and the account, behind the wheel.
	await _open_home(true)
	var names := _put_friends()
	_home._buttons._open_sound(true)
	var account := Account.new()
	account.drawing = TouchButton.Drawing.GEAR  # only to have the room of a drawing
	account.text = "Compte"
	account.position = Vector2(72.0, 72.0)
	account.size = Vector2(160.0, 52.0)
	_home._buttons.add_child(account)
	await _take("roue")
	names.free()
	account.free()
	_home.set_process(false)
	_home._buttons.close()
	await _show_paper("invite", "Tu joues en invité", "", [], "invite_compte")
	await _show_paper("compte", "Bilou")
	await _show_paper("pseudo", "Bilou")
	await _show_paper("supprimer", "Bilou")
	get_tree().quit(0)


## The page before the game: a picture of the island, the two choices, « Confidentialité ». Gives back what it hid.
func _show_first_page(title: String, kept := "") -> Array:
	var play: Control = _home.get_node("AccueilBoutons/Jouer")
	play.text = "Jouer en invité"  # outside the paper: the box is not for it
	var over: CanvasLayer = _home.get_node("AccueilBoutons")
	var hidden: Array = over.get_children().filter(func(one: Node) -> bool: return (one is TouchButton or one is PlaceNames) and one.visible and one != play)
	for one: Control in hidden:  # this page comes before the game: nothing to set yet
		one.hide()
	var sign_in := SignIn.new()
	SignIn.button = ImageTexture.create_from_image(Image.load_from_file("res://ux/google.png"))
	over.add_child(sign_in)
	sign_in.anchor_top = 1.0
	sign_in.anchor_bottom = 1.0
	sign_in.offset_bottom = play.offset_top - 12.0
	sign_in.offset_top = sign_in.offset_bottom - 138.0
	GameScreen.lay_bar(sign_in, 12.0)
	var privacy := Privacy.new()
	var words := Presentation.new()
	words.kept = kept
	for one: Control in [privacy, words]:
		one.set_anchors_preset(Control.PRESET_FULL_RECT)
		over.add_child(one)
	await _take(title)
	print("connexion, invité ", play.get_global_rect())
	for one: Control in [sign_in, privacy, words]:
		one.free()
	return hidden


func _open_home(is_later: bool) -> void:
	if _home:
		_home.free()
	var path := "user://amis%s.json" % is_later
	var memory := GameMemory.new(path)
	if is_later:
		memory.add_time(1, 21.34)
		for feat in ["arrivee", "minute"]:
			memory.add_feat(feat)
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	await _wait(1.5)


## The small Uravis, on the ground, and their name.
func _put_friends() -> Control:
	var places: HomePlaces = _home._places
	for one: Array in SMALL_ONES:
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.material_override = Balls.get_look(one[0])
		var ground := places.put_on_ground(GROUP + one[1])
		ground.y = HomePlaces.GROUND_M + one[2] * 0.96
		ball.transform = Transform3D(Basis.from_euler(Vector3(0.5, 0.5, 0.25)).scaled(Vector3.ONE * one[2] * 2.0), ground)
		_home.add_child(ball)
	var camera: Camera3D = _home.get_node("Camera")
	var written := FriendsName.new()
	written.set_anchors_preset(Control.PRESET_FULL_RECT)
	written.at = camera.unproject_position(Vector3(GROUP.x, HomePlaces.GROUND_M + 1.05, GROUP.y))
	_home.get_node("AccueilBoutons").add_child(written)
	print("amis à ", camera.unproject_position(Vector3(GROUP.x, HomePlaces.GROUND_M + 0.4, GROUP.y)), " nom ", written.at, " atelier ", _home.get_zone("atelier"), " livre ", _home.get_zone("arbre"), " jouer ", _home.get_node("AccueilBoutons/Jouer").get_global_rect())
	return written


func _look_at_friends(hidden_px := 0.0) -> void:
	var camera: HomeCamera = _home.get_node("Camera")
	var at := Vector3(GROUP.x, HomePlaces.GROUND_M, GROUP.y)
	var view := camera._look(at, {"from": Vector3(-1.2, 5.2, 9.0), "to": Vector3(0.0, 0.5, 0.0)}, 1150.0, GameScreen.get_frame().y - (0.0 if GameScreen.is_lying() else hidden_px))
	view.aside_px = GameScreen.WIDTH / 2.0 if GameScreen.is_lying() else 0.0
	camera.use(view)


func _show_paper(kind: String, value := "", mistake := "", friends: Array = [], title := "") -> void:
	var paper := SHEET.instantiate()
	paper.set_script(Paper)
	_home.add_child(paper)
	paper.kind = kind
	paper.value = value
	paper.mistake = mistake
	paper.friends = friends
	paper.show_it()
	var keyboard: Keyboard
	if kind in Paper.WRITTEN:
		keyboard = Keyboard.new()
		var layer := CanvasLayer.new()
		layer.layer = 9
		paper.add_child(layer)
		layer.add_child(keyboard)
		var screen := get_viewport().get_visible_rect().size
		keyboard.position = Vector2(0.0, paper.above)
		keyboard.size = Vector2(screen.x, screen.y - paper.above)
		print(kind, " libre ", paper.above, " boutons ", paper._main.get_global_rect())
	await _wait(0.8)
	await _take(title if title else kind)
	paper.free()


func _take(title: String) -> void:
	await _wait(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_folder + "/%s.png" % title)
	print(title, ".png")


func _wait(time_s: float) -> void:
	await get_tree().create_timer(time_s).timeout
