# Which of the two islets a gesture from the ring reaches: one line for each length and each number of pictures per second, one sign for each angle (1, 2, or a dot when it stops before).
# From the root, C a new folder: python -m espace.developpeur.deux_ilots C && cp espace/developpeur/sondes/fourche.* C/tests/ && godot --headless --path C --import && timeout 60 godot --headless --path C res://tests/fourche.tscn
extends Node

const LENGTHS_PX: Array[float] = [150.0, 185.0, 230.0, 325.0]
const WIDEST_DEG := 30
const STEP_DEG := 3
const GESTURE_S := 0.15
const LONGEST_S := 6.0
const FRAMES_PER_S: Array[int] = [60, 10, 5]


func _ready() -> void:
	var places: HomePlaces = load("res://accueil/reperes.tscn").instantiate()
	add_child(places)
	for stage in 2:
		places.set_stage(stage)
		for pixels in LENGTHS_PX:
			for fps in FRAMES_PER_S:
				var line := ""
				for angle_deg in range(-WIDEST_DEG, WIDEST_DEG + 1, STEP_DEG):
					line += {"ilot": "1", "ilot2": "2", "": "."}[_send(places, pixels, angle_deg, fps)]
				print("étape %d, %.0f px, %d images par s, de -%d à %d° : %s" % [stage, pixels, fps, WIDEST_DEG, WIDEST_DEG, line])
	get_tree().quit()


func _send(places: HomePlaces, pixels: float, angle_deg: float, fps: int) -> String:
	var ball := HomeBall.new()
	add_child(ball)
	ball.set_process(false)
	ball.begin(places)
	var frames := roundi(GESTURE_S * fps)
	for frame in int(LONGEST_S * fps):
		if frame < frames:
			ball.push(Vector2.UP.rotated(deg_to_rad(angle_deg)) * pixels / frames)
		ball._process(1.0 / fps)
	var reached := ball.get_islet()
	ball.free()
	return reached
