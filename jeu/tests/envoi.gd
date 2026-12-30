# The ball that the finger sends to the islet: a good gesture from the ring stops there, a small one does not arrive, the ball is never over the water, nothing pulls it, and the finger brings it back over the bridge.
extends Node

const GOOD_PX: Array[float] = [185.0, 230.0, 325.0]  # of the phone. His own on the island: 135 to 330
const SMALL_PX := 55.0
const GOOD_DEG := 15
const ANGLES_DEG: Array[int] = [-90, -60, -40, -30, -15, -10, -5, 0, 5, 10, 15, 30, 40, 60, 90]
const GESTURE_FRAMES := 9  # 0.15 s, like his
const FRAMES_PER_S: Array[int] = [60, 5]
const LONGEST_S := 6.0
const RANDOM_PUSHES := 400
const EDGE_M := 0.03  # the road is not quite straight where the bridge begins
const ISLET_HALF := Vector2(2.2, 1.8)
const BACK_PX := 150.0
const MOST_GESTURES := 4  # from behind the mast
const BACK_DEG: Array[int] = [-15, 0, 15]

var _failures := 0
var _places: HomePlaces


func _ready() -> void:
	_places = load("res://accueil/reperes.tscn").instantiate()
	add_child(_places)
	for stage in 2:
		_places.set_stage(stage)
		for fps in FRAMES_PER_S:
			for angle_deg in ANGLES_DEG:
				_check("étape %d, %d images par s : un petit geste à %d° n'arrive pas" % [stage, fps, angle_deg], not _send(SMALL_PX, angle_deg, fps))
				for pixels in GOOD_PX:
					var has_arrived := _send(pixels, angle_deg, fps)
					if absi(angle_deg) <= GOOD_DEG:
						_check("étape %d, %d images par s : %.0f px à %d° arrive" % [stage, fps, pixels, angle_deg], has_arrived)
		_check_bridge(stage)
		_check_back(stage)
		_check_anywhere(stage)
	get_tree().quit(1 if _failures else 0)


func _check(rule: String, is_true: bool) -> void:
	if not is_true:
		_failures += 1
		printerr("ECHEC ", rule)


func _make_ball() -> HomeBall:
	var ball := HomeBall.new()
	add_child(ball)
	ball.set_process(false)
	ball.begin(_places)
	return ball


## Not from keep_in: on the land or on the islet with the whole ball, or in the middle of the bridge.
func _is_dry(ball: HomeBall) -> bool:
	var at := HomePlaces.STAGES[_places.stage]
	var flat := Vector2(ball.global_position.x, ball.global_position.z)
	if flat.y > at.north_m + 0.25:
		return ((flat - at.middle) / (at.half - Vector2.ONE * 0.2)).length() < 1.0
	if ((flat - at.ilot) / (ISLET_HALF - Vector2.ONE * 0.2)).length() < 1.0:
		return true
	var aside_m := absf(flat.x - at.ilot.x - 0.7)
	if flat.y > at.ilot.y and flat.y < at.ilot.y + HomePlaces.BRIDGE_END_M:  # the end of the planks, on the islet
		return aside_m < HomePlaces.BRIDGE_WIDTH_M / 2.0 - 0.2 + EDGE_M
	return flat.y > at.ilot.y and aside_m < HomePlaces.ROAD_HALF_M + EDGE_M


func _send(pixels: float, angle_deg: float, fps: int) -> bool:
	var ball := _make_ball()
	var frames := maxi(roundi(GESTURE_FRAMES * fps / 60.0), 1)
	var is_dry := true
	for frame in int(LONGEST_S * fps):
		if frame < frames:
			ball.push(Vector2.UP.rotated(deg_to_rad(angle_deg)) * pixels / frames)
		ball._process(1.0 / fps)
		is_dry = is_dry and _is_dry(ball)
	_check("étape %d : jamais à l'eau, %.0f px à %.0f°" % [_places.stage, pixels, angle_deg], is_dry)
	var has_arrived := ball.get_islet() == "ilot"
	_check("étape %d : arrêtée, %.0f px à %.0f°" % [_places.stage, pixels, angle_deg], ball.is_still())
	ball.free()
	return has_arrived


## Stopped in the middle of the bridge: a push goes on, another comes back.
func _check_bridge(stage: int) -> void:
	for way: Vector2 in [Vector2.UP, Vector2.DOWN]:
		var ball := _make_ball()
		var at := HomePlaces.STAGES[stage]
		ball._place = Vector2(at.ilot.x + 0.7, at.north_m - 1.0)
		ball.push(way * 100.0)
		for frame in 120:
			ball._process(1.0 / 60.0)
		_check("étape %d : du pont, une poussée vers %s" % [stage, way], ball.get_islet() == "ilot" if way == Vector2.UP else _places.is_on_land(ball._place))
		ball.free()


## From everywhere on the islet: it stays where it is left, and some gestures towards the bridge bring it back on the land.
func _check_back(stage: int) -> void:
	var middle: Vector2 = HomePlaces.STAGES[stage].ilot
	var tried := 0
	var worst := 0
	for x in range(-7, 8):
		for z in range(-6, 7):
			var from := middle + Vector2(x, z) * 0.2
			if _places.keep_in(from) != from:
				continue
			for angle_deg in BACK_DEG:
				var ball := _make_ball()
				ball._place = from
				for frame in 60:
					ball._process(1.0 / 60.0)
				_check("étape %d : laissée en %s, elle y reste" % [stage, from], ball._place == from)
				var gestures := 0
				var is_dry := true
				while not _places.is_on_land(ball._place) and gestures < 9:
					gestures += 1
					var end := Vector2(middle.x + HomePlaces.BRIDGE_SIDE_M, middle.y + HomePlaces.BRIDGE_END_M)
					var way := ball._place.direction_to(end) if ball._place.y < end.y - 0.2 else Vector2.DOWN
					for frame in 60:
						if frame < GESTURE_FRAMES:
							ball.push(way.rotated(deg_to_rad(angle_deg)) * BACK_PX / GESTURE_FRAMES)
						ball._process(1.0 / 60.0)
						is_dry = is_dry and _is_dry(ball)
				_check("étape %d : retour depuis %s à %d°, jamais à l'eau" % [stage, from, angle_deg], is_dry)
				worst = maxi(worst, gestures)
				tried += 1
				ball.free()
	print("étape %d : retour de l'îlot en %d gestes au plus, %d essais" % [stage, worst, tried])
	_check("étape %d : retour de l'îlot (%d gestes, %d essais)" % [stage, worst, tried], tried > 30 and worst <= MOST_GESTURES)


func _check_anywhere(stage: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var ball := _make_ball()
	var is_dry := true
	var arrivals := 0
	for i in RANDOM_PUSHES:
		var was_on_land := _places.is_on_land(ball._place)
		ball.push(Vector2.from_angle(random.randf() * TAU) * random.randf_range(50.0, 400.0))
		for frame in random.randi_range(5, 60):
			ball._process(1.0 / 60.0)
			is_dry = is_dry and _is_dry(ball)
		if was_on_land and not _places.is_on_land(ball._place):
			arrivals += 1
	_check("étape %d : jamais à l'eau, %d poussées au hasard" % [stage, RANDOM_PUSHES], is_dry)
	_check("étape %d : au hasard, elle passe le pont parfois (%d)" % [stage, arrivals], arrivals > 0)
	ball.free()
