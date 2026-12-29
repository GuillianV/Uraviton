# The seven balls in the real level, on grass, earth, stone and sand, with the real camera: one place each second, 0.1 s per picture is enough to see them roll.
# Pictures: TAILLES=390x665 python espace/artiste/regarder.py DOSSIER res://vitrines/boules.tscn 0.5,1.5,2.5,3.5
# Arguments: une=agate: this ball only, in the place of the real one. vite=20: metres per second at which they turn, 0 = still.
extends Node3D

const PLACES := [[0, "depart", 20.0], [0, "montee", 3.0], [0, "sommet", 3.5], [1, "sable jaune", 1.5]]  # [road, point, metres after it]: grass, earth, stone, sand
const COLUMNS := 4
const GAP_M := 1.35

var _game: Node3D
var _only := ""
var _speed := 0.0
var _rows: Node3D
var _shown := -1
var _time_s := 0.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"une": _only = parts[1]
			"vite": _speed = parts[1].to_float()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://niveaux/tutoriel.json"))
	for point: Dictionary in data.chemins[0].points:
		if point.get("nom") == "sommet":
			point.matiere = "granit"  # no floor of stone in this level: lent by the top of the hill
	var copy := "user://boules_%d.json" % OS.get_process_id()
	FileAccess.open(copy, FileAccess.WRITE).store_string(JSON.stringify(data))
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = copy
	add_child(_game)
	DirAccess.remove_absolute(copy)
	_game.set_physics_process(false)
	_game.get_node("Bille").freeze = true
	_game.get_node("EcranJeu").hide()
	_rows = Node3D.new()
	add_child(_rows)
	var ids := [_only] if _only else Balls.NAMES.keys()
	for i in ids.size():
		var ball := MeshInstance3D.new()
		ball.mesh = _game.get_node("Bille/Dessin").mesh
		ball.material_override = Balls.get_look(ids[i])
		var column := i % COLUMNS
		var in_row := mini(ids.size() - i + column, COLUMNS)
		ball.position = Vector3((column - (in_row - 1) / 2.0) * GAP_M, 0, -(i / COLUMNS) * GAP_M * 1.2)
		ball.rotation = Vector3(0.5, 0.6, 0.2)
		_rows.add_child(ball)
	_game.get_node("Bille/Dessin").hide()


func _physics_process(delta: float) -> void:
	var wanted := mini(int(_time_s), PLACES.size() - 1)
	_time_s += delta
	for ball: Node3D in _rows.get_children():
		ball.rotate_x(-_speed / 0.5 * delta)
	if wanted == _shown:
		return
	_shown = wanted
	var road: LevelRoad = _game.level.roads[PLACES[wanted][0]]
	var at_m: float = road.points[road.find_point(PLACES[wanted][1])].at_m + PLACES[wanted][2]
	var place := road.get_place(at_m) + Vector3.UP * Level.BALL_RADIUS_M
	var heading: float = road.slices[road.find_slice(at_m)].get_heading()
	_game.get_node("Bille").go_to(place)
	_game.get_node("Camera").place_behind(heading)
	_rows.position = place
	_rows.rotation.y = heading
	_rows.reset_physics_interpolation()
