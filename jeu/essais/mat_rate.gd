# A ball goes past the mast without touching it, at exactly 6, 12 and 16 m/s: does it stay on the court?
# godot --headless --path jeu --fixed-fps 60 res://essais/mat_rate.tscn -- [part=1/6]
# It starts level with the mast, 1.4 to 7 m beside it, up to 60 degrees aslant, onward (« aller ») or back toward the big gap (« retour »).
# The finger: « rien », « tard » (goes on pushing the same way for 0.5 s) or « insiste » (for 4 s, the worst case).
extends Node3D

const SPEEDS: Array[float] = [6.0, 12.0, 16.0]
const ASIDE: Array[float] = [-7.0, -5.0, -3.0, -1.4, 1.4, 3.0, 5.0, 7.0]
const ANGLES: Array[float] = [-60.0, -40.0, -20.0, 0.0, 20.0, 40.0, 60.0]
const FINGERS := {"rien": 0.0, "tard": 0.5, "insiste": 4.0}  # how long it pushes, in seconds
const LONGEST_S := 14.0
const FLICK_PX := 290.0  # his usual one, every 0.32 s
const EVERY_TICKS := 38
const TOUCHES := 7
const HALF_WIDE_M := 8.0
const BEHIND_M := 16.0

var _game: Node3D
var _ball: RigidBody3D


func _ready() -> void:
	var part := [1, 1]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("part="):
			part = Array(argument.trim_prefix("part=").split("/")).map(func(word: String) -> int: return int(word))
	_game = load("res://niveaux/tutoriel.tscn").instantiate()
	add_child(_game)
	_ball = _game.get_node("Bille")
	var index := 0
	for back in 2:
		for speed in SPEEDS:
			for finger: String in FINGERS:
				for aside in ASIDE:
					for angle in ANGLES:
						index += 1
						if index % part[1] == part[0] % part[1]:
							var line := {"sens": "retour" if back else "aller", "v": speed, "doigt": finger, "cote": aside, "angle": angle}
							line.merge(await _throw(line))
							print("LANCER ", JSON.stringify(line))
	get_tree().quit(0)


func _throw(asked: Dictionary) -> Dictionary:
	var mast: Vector3 = _game.level.finish.place
	_game._begin()
	_ball.go_to(mast + Vector3.RIGHT * asked.cote)
	_ball._deaf_s = 0.0
	await get_tree().physics_frame
	var way := Vector3(0, 0, 1 if asked.sens == "retour" else -1).rotated(Vector3.UP, deg_to_rad(asked.angle))
	_ball.linear_velocity = way * asked.v
	_ball.angular_velocity = Vector3.UP.cross(way) * asked.v / 0.5
	var before := _ball.global_position
	var far := 0.0
	var high := 0.0
	var tick := 0
	var travel := Vector2.ZERO
	while tick < 120 * LONGEST_S:
		await get_tree().physics_frame
		tick += 1
		var place := _ball.global_position
		var speed := _ball.linear_velocity.length()
		if place.distance_to(before) > 1.5:
			return {"fin": "CHUTE", "x": snappedf(before.x, 0.1), "z": snappedf(before.z, 0.1), "t": tick / 120.0}
		before = place
		far = maxf(far, mast.z - place.z)
		high = maxf(high, place.y)
		# Over a wall of the court. Past its open side, the big gap, the ball only falls.
		if absf(place.x - mast.x) > HALF_WIDE_M + 1.0 and place.z < mast.z + BEHIND_M or mast.z - place.z > BEHIND_M + 1.0:
			return {"fin": "HORS DES MURS", "x": snappedf(place.x, 0.1), "z": snappedf(place.z, 0.1), "t": tick / 120.0}
		if _game._is_finished:
			return {"fin": "touche", "loin": snappedf(far, 0.1), "haut": snappedf(high, 0.01), "t": tick / 120.0}
		if tick < 120 * FINGERS[asked.doigt]:
			if tick % EVERY_TICKS == 1:
				travel = Vector2(way.x, way.z).rotated(_ball.camera.get_push_heading()) * FLICK_PX
			if tick % EVERY_TICKS < TOUCHES * 2 and tick % 2 == 1:
				_ball.push(travel / TOUCHES)
		elif speed < 0.05:
			break
	return {"fin": "reste", "loin": snappedf(far, 0.1), "haut": snappedf(high, 0.01), "x": snappedf(before.x, 0.1), "z": snappedf(before.z, 0.1), "t": tick / 120.0}
