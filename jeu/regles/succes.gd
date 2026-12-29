# Recognizes the feats of memoire.gd during a game, from the places of the ball alone: it changes nothing and shows nothing.
# partie.gd calls begin, look at each step, then fall or finish. A game gives one feat at most, at the mast. What counts exactly: docs/developpeur/memoire.md
class_name FeatWatcher
extends RefCounted

const GARDEN := 1  # the number of the level « Le jardin »
const MINUTE_S := 60.0
const LONG_FLIGHT_M := 40.0
const AIR_M := 0.25  # under the ball: less is rolling, or a small jump of the floor
const SHORTEST_JUMP_S := 0.3
const STEP_M := 0.25  # between two looks: a wall is 0.6 m thick
const WALL_UP_M := 0.5  # above the floor beside it
const DEEPEST_M := 40.0
## Which one a finish gives, when several were done in the same game. The first finish ever gives only itself.
const FIRST_GIVEN: Array[String] = ["grand_vol", "mat_en_vol", "mur", "sans_chute", "minute"]

## Done since the start of this game, even those that the player already has.
var done: Array[String] = []

var _level: Level
var _ball: RID  # not to be seen by the looks downwards
var _falls := 0
var _old := Vector3.INF
var _left_floor_at := Vector3.INF
var _air_s := 0.0
var _last_place := Vector3.INF  # of the look before
var _before_wall := Vector3.INF  # the last place before the wall that is under the ball
var _wall_right: Vector3
var _is_over_wall := false  # a wall was crossed, the ball is not back on the road yet


func _init(level: Level, ball: RID) -> void:
	_level = level
	_ball = ball


## A new game.
func begin() -> void:
	done.clear()
	_falls = 0
	_forget()


## The ball goes back to a relay: a flight or a wall that ends in a fall gives nothing.
func fall() -> void:
	_falls += 1
	_forget()


func look(place: Vector3, delta: float) -> void:
	if _old == Vector3.INF:
		_old = place
	if _left_floor_at != Vector3.INF:
		_air_s += delta
	var steps := maxi(1, ceili(_old.distance_to(place) / STEP_M))
	for step in range(1, steps + 1):
		_look_at(_old.lerp(place, float(step) / steps))
	_old = place


## The ball touches the mast, on the floor or in the air. Gives the new feat, or "". owned: those that the player already has.
func finish(time_s: float, owned: Array[String]) -> String:
	if _level.number == GARDEN:
		if time_s < MINUTE_S:
			_note("minute")
		if _falls == 0:
			_note("sans_chute")
	if _left_floor_at != Vector3.INF and _air_s >= SHORTEST_JUMP_S:
		_note("mat_en_vol")
	_land(_old)
	_tell_wall()
	if GameMemory.FIRST_FINISH not in owned:
		return GameMemory.FIRST_FINISH
	for feat in FIRST_GIVEN:
		if feat in done and feat not in owned:
			return feat
	return ""


func _note(feat: String) -> void:
	if feat not in done:
		done.append(feat)


func _forget() -> void:
	_old = Vector3.INF
	_last_place = Vector3.INF
	_left_floor_at = Vector3.INF
	_before_wall = Vector3.INF
	_is_over_wall = false


func _look_at(place: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(place, place + Vector3.DOWN * DEEPEST_M, 1, [_ball])
	var hit := _level.get_world_3d().direct_space_state.intersect_ray(query)
	var slice := _level._find_nearest(place)
	var aside_m := (place - slice.place).dot(slice.right)
	_look_for_wall(place, hit, slice, aside_m)
	if not hit or place.y - Level.BALL_RADIUS_M - hit.position.y >= AIR_M:
		if _left_floor_at == Vector3.INF:
			_left_floor_at = place
			_air_s = 0.0
		return
	_land(place)
	if slice.has_floor and absf(aside_m) < slice.half_m:
		_tell_wall()


func _land(place: Vector3) -> void:
	if _left_floor_at != Vector3.INF and Vector2(place.x - _left_floor_at.x, place.z - _left_floor_at.z).length() > LONG_FLIGHT_M:
		_note("grand_vol")
	_left_floor_at = Vector3.INF


func _tell_wall() -> void:
	if _is_over_wall:
		_note("mur")
	_is_over_wall = false


## From one side of a wall to the other: coming back on the same side, or leaving by its end, is not going over it.
func _look_for_wall(place: Vector3, hit: Dictionary, slice: LevelRoad.Slice, aside_m: float) -> void:
	var is_wall: bool = hit and hit.collider.name == "Chemin" and absf(aside_m) > slice.half_m \
			and slice.point["droite" if aside_m > 0.0 else "gauche"] == "mur" and hit.position.y > slice.place.y + WALL_UP_M
	if is_wall:
		if _before_wall == Vector3.INF:
			_before_wall = _last_place
		_wall_right = slice.right
	elif _before_wall != Vector3.INF:
		if absf((place - _before_wall).dot(_wall_right)) >= Level.WALL_THICKNESS_M:
			_is_over_wall = true
		_before_wall = Vector3.INF
	_last_place = place
