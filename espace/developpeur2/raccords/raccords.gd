# Every place where the walls and the borders of a level meet, end or change, seen from near, from the height of the camera of the game, both ways along the road.
# Run by planche.py in a copy of the game. The places are read in the file of the level, not in the walls: the same before and after a change.
# Arguments after "--": dossier=/tmp/x [niveau=res://...] [seulement=3,8] [liste=1: only prints] [ombre=1: the ball stands against the wall]
extends Node3D

const SIZE := Vector2i(480, 480)
const BACK_M := 5.5
const UP_M := 4.7
const ASIDE_M := 1.6  # towards the middle of the road
const FOV_DEG := 40.0
const SAME_JOINT_M := 2.5
const WARM_UP := 3

var _game: Node3D
var _level: Level
var _joints: Array[Dictionary] = []  # {what, slice, side, place, road}


func _ready() -> void:
	var folder := ""
	var path := "res://niveaux/tutoriel.json"
	var only: PackedStringArray = []
	var is_list := false
	var has_ball := false
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"dossier": folder = parts[1]
			"niveau": path = parts[1]
			"seulement": only = parts[1].split(",")
			"liste": is_list = parts[1] == "1"
			"ombre": has_ball = parts[1] == "1"
	get_window().size = SIZE
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = path
	add_child(_game)
	_game.set_physics_process(false)
	_level = _game.level
	_find_joints()
	var list := []
	for i in _joints.size():
		var joint := _joints[i]
		list.append({"n": i + 1, "quoi": joint.what, "chemin": joint.road.name, "m": snappedf(joint.slice.at_m, 0.1), "cote": "gauche" if joint.side < 0.0 else "droite", "x": snappedf(joint.place.x, 0.1), "z": snappedf(joint.place.z, 0.1)})
		print("RACCORD ", JSON.stringify(list[-1]))
	if is_list:
		get_tree().quit()
		return
	FileAccess.open(folder.path_join("liste.json"), FileAccess.WRITE).store_string(JSON.stringify(list))
	var ball: RigidBody3D = _game.get_node("Bille")
	ball.freeze = true
	ball.visible = has_ball
	_game.get_node("EcranJeu").hide()
	var camera := Camera3D.new()
	camera.fov = FOV_DEG
	add_child(camera)
	for i in _joints.size():
		if only and str(i + 1) not in only:
			continue
		var joint := _joints[i]
		var slice: LevelRoad.Slice = joint.slice
		if has_ball:
			ball.global_position = slice.get_corner(joint.side, -Level.BALL_RADIUS_M - 0.01, Level.BALL_RADIUS_M)
			ball.reset_physics_interpolation()
		for sense: float in [1.0, -1.0]:
			camera.global_position = joint.place - slice.way * sense * BACK_M - slice.right * joint.side * ASIDE_M + Vector3.UP * (UP_M - 0.4)
			camera.look_at(joint.place)
			camera.make_current()
			for frame in WARM_UP:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(folder.path_join("%02d%s.png" % [i + 1, "a" if sense > 0.0 else "b"]))
	get_tree().quit()


func _get_kind(road: LevelRoad, i: int, side: float) -> String:
	if i < 0 or i >= road.slices.size() - 1 or not road.slices[i].has_floor:
		return "rien"
	return road.slices[i].point["gauche" if side < 0.0 else "droite"]


## Forks first: where two reasons are near each other, the first one gives its name.
func _find_joints() -> void:
	for road in _level.roads:
		for side: float in [-1.0, 1.0]:
			var was_free := true
			for i in road.slices.size() - 1:
				var kind := _get_kind(road, i, side)
				var is_free := kind == "rien" or not _level._is_on_other_floor(road, i, side, kind == "mur")
				if i > 0 and is_free != was_free:
					_add("fourche", road, i, side)
				was_free = is_free
	for shape: Node3D in _level.get_node("Blocs").get_children():
		var half: Vector3 = shape.shape.size / 2.0
		for x: float in [-half.x, half.x]:
			for z: float in [-half.z, half.z]:
				var corner := shape.position + shape.basis * Vector3(x, 0.0, z)
				for road in _level.roads:
					var slice := _get_nearest(road, corner)
					var across := (corner - slice.place).dot(slice.right)
					if absf(absf(across) - slice.half_m) < Level.WALL_THICKNESS_M + 0.1 and absf((corner - slice.place).dot(slice.way)) < 1.0:
						_add("bloc", road, road.slices.find(slice), signf(across))
	for road in _level.roads:
		for k in road.points.size():
			var point := road.points[k]
			if road != _level.roads[0] and k in [0, road.points.size() - 1]:
				continue  # inside the main road
			var i := road.find_slice(point.at_m)
			for side: float in [-1.0, 1.0]:
				var before := _get_kind(road, i - 1, side)
				var after := _get_kind(road, i, side)
				if before != after:
					_add("trou" if "rien" in [before, after] else "mur ou bordure", road, i, side)
				if after == "rien" and before == "rien":
					continue
				if absf(point.turn_rad) > 0.1:
					_add("virage", road, i, side)
				if k > 0 and absf(point.slope - road.points[k - 1].slope) > 0.02:
					_add("pente", road, i, side)
				if k > 0 and point.matiere != road.points[k - 1].matiere:
					_add("sol", road, i, side)
				if k < road.points.size() - 1 and point.largeur != road.points[k + 1].largeur and after != "rien":
					_add("largeur", road, road.find_slice((point.at_m + road.points[k + 1].at_m) / 2.0), side)


func _add(what: String, road: LevelRoad, i: int, side: float) -> void:
	var slice := road.slices[i]
	var place := slice.get_corner(side, 0.3, 0.4)
	for joint in _joints:
		if joint.place.distance_to(place) < SAME_JOINT_M:
			return
	_joints.append({"what": what, "slice": slice, "side": side, "place": place, "road": road})


func _get_nearest(road: LevelRoad, place: Vector3) -> LevelRoad.Slice:
	var best := road.slices[0]
	for slice in road.slices:
		if slice.place.distance_squared_to(place) < best.place.distance_squared_to(place):
			best = slice
	return best
