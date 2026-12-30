# The book of the home island, for the pictures of M154: the list with the six feats, the detail of « minute », then a list of 31 levels with the finger on the rail. The levels of the last one are only numbers: they are made here.
extends Node

const HOME := preload("res://accueil/accueil.tscn")
const SHOWN_S := 2.0

var _home: Node


func _ready() -> void:
	GameScreen.density = 2.0
	_open()
	await _wait(1.0)
	_home._go_to("arbre")
	await _wait(SHOWN_S)
	_home._sheet._show_detail("minute")
	await _wait(SHOWN_S)
	_home._sheet.go_back()
	_home._sheet.show_groups(_make_groups(), 12)
	await _wait(1.0)
	var rail: SlideZone = _home._sheet._rail
	rail.is_down = true
	_home._sheet._press_rail(Vector2(20.0, _home._sheet._get_rail_y(17, _home._sheet.height)))


func _open() -> void:
	var path := "user://prises_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	for feat: String in Feats.ALL:
		memory.add_feat(feat, 1)
	memory.add_time(1, 47.3)
	memory.add_time(1, 52.18)
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	DirAccess.remove_absolute(path)


func _make_groups() -> Array:
	var groups: Array = []
	for i in 31:
		var rows: Array = []
		for feat: String in Feats.ALL:
			rows.append({"feat": feat, "text": Texts.read(Feats.ALL[feat].text), "icon": Feats.ALL[feat].icon})
		groups.append({"name": str(i), "rows": rows})
	return groups


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
