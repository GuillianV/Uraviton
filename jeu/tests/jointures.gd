# The ball never leaves the ground by itself: not where two flat floors meet, not at the foot of the ramp, not on the ramp.
# godot --headless --path jeu --fixed-fps 60 res://tests/jointures.tscn
extends Node3D

const RADIUS_M := 0.5
const TICKS_PER_S := 120
const RAMP_SLOPE := 0.1763  # 10 degrees
const SPEEDS_MPS: Array[float] = [4.0, 7.0, 9.0, 10.5, 12.0]
const STARTS := 3  # at 12 m/s the ball moves 0.1 m each step: where it meets the joint changes the shock
const START_STEP_M := 0.035
const DROP_M := 1.0
## The highest that the ball may be over the ground: a flat floor, a real shock against the slope, or a flight over a slope.
enum Ground { FLAT, SHOCK, FLIGHT }
const HIGHEST_FLAT_M := 0.005
const HIGHEST_SHOCK_M := 0.02
## Name, x, z of the joint, way along z, height of the floor before it, distance rolled after it, kind.
const CROSSINGS := [
	["plaine vers virages", -11.0, 0.0, -1.0, 0.0, 1.5, Ground.FLAT], ["virages vers plaine", -11.0, 0.0, 1.0, 0.0, 1.5, Ground.FLAT],
	["plaine vers planche", 13.0, 0.0, -1.0, 0.0, 1.5, Ground.FLAT], ["planche vers plaine", 13.0, 0.0, 1.0, 0.0, 1.5, Ground.FLAT],
	["planche vers retour", 13.0, -12.0, -1.0, 0.0, 1.5, Ground.FLAT], ["retour vers planche", 13.0, -12.0, 1.0, 0.0, 1.5, Ground.FLAT],
	["pied de la rampe, en montant", 0.0, 0.0, -1.0, 0.0, 2.5, Ground.SHOCK], ["pied de la rampe, en descendant", 0.0, 0.0, 1.0, RAMP_SLOPE, 1.5, Ground.FLIGHT],
	["haut de la rampe, en montant", 0.0, -10.0, -1.0, 9.0 * RAMP_SLOPE, 1.5, Ground.FLIGHT], ["haut de la rampe, en descendant", 0.0, -10.0, 1.0, 10.0 * RAMP_SLOPE, 8.0, Ground.FLIGHT],
]

@onready var _ball: RigidBody3D = $Principal/Bille
@onready var _camera: Camera3D = $Principal/Camera

var _boxes: Array[CollisionShape3D] = []


func _ready() -> void:
	_boxes.assign($Principal/Terrain/Sols.get_children())
	var failures := PackedStringArray()
	for crossing: Array in CROSSINGS:
		var worst := PackedStringArray()
		for speed in SPEEDS_MPS:
			var highest := 0.0
			for start in STARTS:
				for is_dropped: bool in [false, true]:
					highest = maxf(highest, await _cross(crossing, speed, start * START_STEP_M, is_dropped))
			worst.append("%.1f" % (highest * 1000.0))
			if highest > _get_limit(crossing[6], speed):
				failures.append("%s, %.1f m/s : la bille quitte le sol de %.0f mm" % [crossing[0], speed, highest * 1000.0])
		print("MESURE %s, à %s m/s : %s mm au-dessus du sol" % [crossing[0], SPEEDS_MPS, " / ".join(worst)])
	for failure in failures:
		printerr("ECHEC ", failure)
	get_tree().quit(1 if failures else 0)


## The greatest gap between the ball and the ground, from 1 m before the joint.
func _cross(crossing: Array, speed: float, shift: float, is_dropped: bool) -> float:
	var way: float = crossing[3]
	_ball.go_to(Vector3(crossing[1], crossing[4] + RADIUS_M + 0.01 + (DROP_M if is_dropped else 0.0), crossing[2] - way * (1.0 + shift)))
	_camera.place_behind(0.0 if way < 0.0 else PI)
	for tick in 90 if is_dropped else 30:
		_ball.linear_velocity = Vector3(0.0, _ball.linear_velocity.y, 0.0)  # it must not slide down the ramp
		await get_tree().physics_frame
	_ball.linear_velocity = Vector3(0.0, _ball.linear_velocity.y, way * speed)
	var highest := 0.0
	for tick in int(TICKS_PER_S * (1.0 + shift + crossing[5]) / speed):
		await get_tree().physics_frame
		highest = maxf(highest, _get_gap(_ball.global_position))
	return highest


func _get_limit(ground: Ground, speed: float) -> float:
	match ground:
		Ground.FLAT: return HIGHEST_FLAT_M
		Ground.SHOCK: return HIGHEST_SHOCK_M
	var gravity: float = 9.81 * _ball.settings.gravity_factor
	return (speed * RAMP_SLOPE) ** 2 / (2.0 * gravity)


func _get_gap(place: Vector3) -> float:
	var nearest := INF
	for box in _boxes:
		var outside: Vector3 = ((box.global_transform.affine_inverse() * place).abs() - box.shape.size / 2.0).max(Vector3.ZERO)
		nearest = minf(nearest, outside.length())
	return nearest - RADIUS_M
