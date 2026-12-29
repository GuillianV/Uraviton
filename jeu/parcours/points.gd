# Reads a level: says what is wrong, tells what each point asks of the ball, and writes the path for the robot.
# godot --headless --path jeu res://parcours/points.tscn -- niveau=res://parcours/exemple.json sortie=/tmp/chemin.json
# chemin=raccourci: the path goes through that road. pas=2: metres between two points of the path.
extends Node

const DRIVING: DrivingSettings = preload("res://bille/conduite.tres")
const EARTH_MPS2 := 9.81
const TICK_S := 1.0 / 120.0


func _ready() -> void:
	var path := "res://niveaux/tutoriel.json"
	var through := ""
	var target := ""
	var step_m := 2.0
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		match parts[0]:
			"niveau": path = parts[1]
			"chemin": through = parts[1]
			"sortie": target = parts[1]
			"pas": step_m = float(parts[1])
			_: push_error("argument inconnu : " + argument)
	var level := Level.open(path)
	if level.problems:
		get_tree().quit(1)
		return
	for road in level.roads:
		_describe(road)
	if target:
		var rows := level.get_points(through, step_m).map(func(place: Vector3) -> Array: return [snappedf(place.x, 0.001), snappedf(place.y, 0.001), snappedf(place.z, 0.001)])
		FileAccess.open(target, FileAccess.WRITE).store_string(JSON.stringify(rows))
		print("%d points écrits dans %s" % [rows.size(), target])
	level.free()
	get_tree().quit(0)


func _describe(road: LevelRoad) -> void:
	print("\nChemin « %s », %.1f m" % [road.name, road.points[-1].at_m])
	for i in road.points.size():
		var point := road.points[i]
		var text := "%6.1f m  %-22s largeur %.1f, %s" % [point.at_m, point.nom if point.nom else "(point %d)" % point.number, point.largeur, point.matiere]
		if absf(point.turn_rad) > LevelRoad.EDGE_TURN_RAD:
			text += ", tourne de %.0f° à %s" % [absf(rad_to_deg(point.turn_rad)), "droite" if point.turn_rad > 0.0 else "gauche"]
		if i < road.points.size() - 1:
			if point.trou:
				text += ", TROU de %.1f m : %s" % [road.points[i + 1].at_m - point.at_m, _tell_jump(road, i)]
			elif absf(point.slope) > 0.001:
				text += ", pente %+.0f %%" % (point.slope * 100.0)
			if i > 0 and point.bend_m > 0.0 and point.slope < road.points[i - 1].slope - 0.001:
				var radius: float = point.bend_m / (road.points[i - 1].slope - point.slope)
				text += ", la bille décolle au-dessus de %.1f m/s" % sqrt(EARTH_MPS2 * DRIVING.gravity_factor * radius)
		print(text)


## By the same sums as bille.gd, for a ball that goes straight and that no finger pushes in the air.
func _tell_jump(road: LevelRoad, i: int) -> String:
	var length: float = road.points[i + 1].at_m - road.points[i].at_m
	var climb: float = road.points[i + 1].en[1] - road.points[i].en[1]
	var slope: float = road.points[i - 1].slope
	for tenth in range(10, int(DRIVING.max_speed_mps * 10.0) + 1):
		var speed := tenth / 10.0
		var rising := speed * slope
		var at := Vector2.ZERO
		while at.x < length and speed > 0.0:
			at += Vector2(speed, rising) * TICK_S
			rising -= EARTH_MPS2 * DRIVING.gravity_factor * TICK_S
			speed = speed * exp(-DRIVING.drag_per_s * TICK_S) - DRIVING.rolling_brake_mps2 * TICK_S
		if at.x >= length and at.y >= climb:
			return "il faut au moins %.1f m/s au bord" % (tenth / 10.0)
	return "impossible à sauter"
