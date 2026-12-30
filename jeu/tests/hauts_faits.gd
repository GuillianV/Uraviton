# The sheet of the book with 1, 6 and 600 feats: only those obtained, a row opens its detail, « Retour » gives the list back at the same row, the rail chooses a level when the finger leaves. The 600 are made here, they are not in the game.
extends "res://tests/doigt.gd"

const HOME := preload("res://accueil/accueil.tscn")
const SHEET := preload("res://interface/feuille_hauts_faits.tscn")
const UPRIGHT := Vector2i(360, 614)
const LYING := Vector2i(932, 516)
const LEVEL_COUNT := 30
const ROWS_BY_GROUP := 20  # with « N’importe quel niveau »: 620 rows
const NO_ROW := Vector2i(-1, -1)

var _home: Home
var _sheet: Sheet


func _ready() -> void:
	get_window().size = UPRIGHT
	_check_days()
	_check_held_medals()
	await _check_first()
	await _check_six()
	await _check_many()
	_quit()


func _make_memory() -> GameMemory:
	var path := "user://hauts_faits_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	return GameMemory.new(path)


func _open_home(memory: GameMemory) -> void:
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	await _wait(0.1)
	await _tap(_home.get_zone("arbre").get_center())
	await _wait(Home.MOVE_S + 0.1)
	_sheet = _home._sheet


func _close_home(memory: GameMemory) -> void:
	_home.free()
	DirAccess.remove_absolute(memory._path)


## In the screen.
func _get_row_place(row: Vector2i) -> Vector2:
	return _sheet._rows.get_global_rect().position + Vector2(120.0, _sheet._groups[row.x].y - _sheet._scroll + _sheet._head_height + (row.y + 0.5) * _sheet._row_height)


func _get_back_place() -> Vector2:
	return _sheet._back.get_global_rect().get_center()


func _is_list() -> bool:
	return _sheet.visible and _sheet.depth == 1 and _sheet._rows.visible and not _sheet._detail


func _check_days() -> void:
	var today := "2026-12-30"
	for sample: Array in [["2026-12-30", "Aujourd’hui"], ["2026-12-29", "Hier"], ["2026-12-28", "28 décembre"], ["2026-12-01", "1er décembre"], ["2025-09-22", "22 septembre 2025"], ["", ""], ["2026-13-01", ""]]:
		_check("jour « %s » : %s" % [sample[0], sample[1]], DayWords.write(sample[0], today) == sample[1])
	_check("hier, au premier de l'an", DayWords.write("2025-12-31", "2026-01-01") == "Hier")


## Drawn shape by shape, a medal stops the picture when the finger comes down on its row.
func _check_held_medals() -> void:
	var pictures: Dictionary = (load("res://interface/icones_hauts_faits.gd") as Script).get_script_constant_map().get("HELD_PICTURES", {})
	_check("chaque médaille a son image toute faite pour la ligne tenue", pictures.has_all(Feats.ALL.values().map(func(feat: Dictionary) -> String: return feat.icon)))


## An old memory: neither the level nor the day is known.
func _check_first() -> void:
	var memory := _make_memory()
	memory.feats.append("arrivee")
	await _open_home(memory)
	_check("un haut fait : une ligne, sous « N’importe quel niveau »", _is_list() and _sheet._groups.size() == 1 and _sheet._groups[0].rows.size() == 1 and _sheet._groups[0].name == Texts.read("group_anywhere"))
	_check("un haut fait : pas de barre", not _sheet._rail.visible)
	await _wait(Sheet.RISE_S + 0.1)
	var held: Array[bool] = []  # at each drawing of the sheet
	var note := func() -> void: held.append(_sheet._rows.is_held)
	_sheet._paper.draw.connect(note)
	var row := _get_row_place(Vector2i(0, 0))
	await _touch(row, true)
	await _drag(_get_back_place())
	await _wait(0.1)
	_check("le doigt sort de la ligne tenue : elle n'est plus jaune", held.size() >= 2 and held[0] and not held.back())
	await _touch(_get_back_place(), false)
	_sheet._paper.draw.disconnect(note)
	await _tap(_get_row_place(Vector2i(0, 0)))
	_check("une ligne touchée ouvre son détail", _sheet.depth == 2 and not _sheet._rows.visible)
	_check("ni niveau, ni jour, ni record inconnus", _sheet._detail.level == "" and _sheet._detail.day == "" and _sheet._detail.best == "")
	_check("l'Uravi débloqué est montré", _sheet._detail.ball == "jaune" and _sheet._uravi.visible)
	await _wait(Sheet.RISE_S + 0.1)
	_home._close_down_to(1)
	await _wait(Sheet.RISE_S + 0.1)
	_check("geste retour : du détail à la liste", _is_list() and _home.place == "arbre")
	_home._close_down_to(0)
	await _wait(Home.MOVE_S + 0.1)
	_check("geste retour : de la liste à l'île", _home.place == "" and not _sheet.visible)
	_close_home(memory)


func _check_six() -> void:
	var memory := _make_memory()
	for feat: String in ["arrivee", "grand_vol", "mur", "mat_en_vol", "sans_chute", "minute"]:
		memory.add_feat(feat, 1)
	memory.add_time(1, 52.18)
	memory.add_time(1, 47.3)
	await _open_home(memory)
	var feats: Array = _sheet._groups.map(func(group: Dictionary) -> Array: return group.rows.map(func(row: Dictionary) -> String: return row.feat))
	_check("six : les deux groupes, dans l'ordre", feats == [["arrivee", "mat_en_vol", "mur", "grand_vol"], ["minute", "sans_chute"]])
	_check("six : pas de barre", not _sheet._rail.visible)
	_check("six : le dernier gagné est à l'écran", _sheet._chosen == 1 and _sheet._rows.get_global_rect().has_point(_get_row_place(Vector2i(1, 0))))
	await _tap(_get_row_place(Vector2i(1, 0)))
	_check("minute : niveau, jour et meilleur temps", _sheet._detail.level == Texts.read(Home.LEVELS.values()[0].name) and _sheet._detail.day == Texts.read("day_today") and _sheet._detail.best == TimeDigits.write(47.3))
	await _wait(Sheet.RISE_S + 0.1)
	await _tap(_get_back_place())
	await _wait(Sheet.RISE_S + 0.1)
	_check("« Retour » : du détail à la liste", _is_list())
	await _tap(_get_row_place(Vector2i(1, 1)))
	_check("sans chute : pas de record", _sheet._detail.best == "" and _sheet._detail.level != "")
	_close_home(memory)


func _check_many() -> void:
	var memory := _make_memory()
	memory.add_feat("minute", 1)
	_sheet = SHEET.instantiate()
	add_child(_sheet)
	_sheet._memory = memory
	_sheet._level_names = {1: "1"}
	var groups: Array = []
	for i in LEVEL_COUNT + 1:
		var rows: Array = []
		for j in ROWS_BY_GROUP:
			var feat: String = Feats.ALL.keys()[(i + j) % Feats.ALL.size()]
			rows.append({"feat": feat, "text": Texts.read(Feats.ALL[feat].text), "icon": Feats.ALL[feat].icon})
		groups.append({"name": str(i), "rows": rows})
	_sheet.show_groups(groups, 12)
	await _wait(Sheet.RISE_S + 0.1)
	var top: float = get_viewport().get_visible_rect().size.y - _sheet.height
	_check("600 : le papier tient dans l'écran", top >= -0.5 and _sheet._paper.get_global_rect().position.y >= -0.5)
	_check("600 : ouverte au niveau demandé", _sheet._get_group() == 12 and is_equal_approx(_sheet._scroll, _sheet._groups[12].y))
	_check("600 : la barre est là", _sheet._rail.visible)

	# The finger on the list
	var from := _get_row_place(Vector2i(12, 4))
	var before: float = _sheet._scroll
	await _touch(from, true)
	for i in 10:
		await _drag(from - Vector2(0.0, 12.0) * (i + 1))
	await _touch(from - Vector2(0.0, 120.0), false)
	_check("un doigt qui glisse bouge la liste, sans ouvrir de ligne", _is_list() and _sheet._scroll > before + 60.0)
	var thrown: float = _sheet._scroll
	await _wait(0.1)
	_check("la liste continue après le doigt", _sheet._scroll > thrown)
	await _tap(from)
	_check("un appui l'arrête, sans ouvrir de ligne", _is_list() and _sheet._speed == 0.0)
	before = _sheet._scroll
	await _tap(from)
	_check("600 : la ligne touchée s'ouvre", _sheet.depth == 2)
	var feat_text: String = "".join(_sheet._detail.lines).replace(" ", "")
	await _wait(Sheet.RISE_S + 0.1)
	await _tap(_get_back_place())
	await _wait(Sheet.RISE_S + 0.1)
	_check("600 : retour à la même place", _is_list() and is_equal_approx(_sheet._scroll, before))
	var found: Vector2i = _sheet._find_row(from - _sheet._rows.get_global_rect().position)
	_check("600 : la même ligne sous le doigt", found != NO_ROW and Texts.read(Feats.ALL[_sheet._groups[found.x].rows[found.y].feat].text).replace(" ", "") == feat_text)

	# The finger on the rail
	var rail: Rect2 = _sheet._rail.get_global_rect()
	_check("la barre prend toute la bande de droite", rail.end.x >= _sheet._paper.get_global_rect().end.x - 0.5 and rail.size.x >= 44.0)
	await _touch(_get_rail_place(3), true)
	await _drag(_get_rail_place(20))
	_check("le doigt sur la barre : le niveau 20 est nommé et montré", _sheet._rail.is_down and _sheet._chosen == 20 and _sheet._get_group() == 20)
	await _touch(_get_rail_place(20), false)
	_check("le doigt parti : le niveau 20 reste", _is_list() and not _sheet._rail.is_down and _sheet._get_group() == 20)
	await _touch(_get_rail_place(5), true)
	await _touch(_get_rail_place(5), false, true)
	_check("doigt repris par le téléphone : la liste revient où elle était", _sheet._get_group() == 20)
	await _tap(_get_rail_place(LEVEL_COUNT))
	_check("le bout de la barre montre le dernier niveau", _sheet._chosen == LEVEL_COUNT and _sheet._get_group() == LEVEL_COUNT)
	await _tap(_get_rail_place(20))

	# Turned
	get_window().size = LYING
	await _wait(0.1)
	_check("tournée : même niveau, papier dans l'écran", _is_list() and absi(_sheet._get_group() - 20) <= 1 and _sheet._paper.get_global_rect().position.y >= -0.5)
	await _tap(_get_row_place(Vector2i(_sheet._get_group(), 2)))
	_check("tournée : une ligne s'ouvre", _sheet.depth == 2)
	get_window().size = UPRIGHT
	await _wait(0.1)
	_check("tournée pendant le détail : il reste", _sheet.depth == 2 and _sheet._paper.get_global_rect().end.y >= get_viewport().get_visible_rect().size.y - 0.5)
	_sheet.go_back()
	await _wait(Sheet.RISE_S + 0.1)
	_check("et la liste revient", _is_list() and absi(_sheet._get_group() - 20) <= 1)
	_sheet.free()
	DirAccess.remove_absolute(memory._path)


func _get_rail_place(group: int) -> Vector2:
	var rail: Rect2 = _sheet._rail.get_global_rect()
	return Vector2(rail.end.x - 8.0, rail.position.y + _sheet._get_rail_y(group, _sheet.height))
