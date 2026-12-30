# The ball of the home island. The finger pushes it on the grass and over the bridge to the islet, and back, never in the water. When it is asked to, it rolls by itself to the mast, until the finger pushes it again.
# Nothing here touches the ball of the game: this one is only a picture.
class_name HomeBall
extends MeshInstance3D

const PUSH_MPS_PER_PX := 0.0975  # px: of the phone
const MAX_MPS := 20.0
const FRICTION_PER_S := 1.2
const ISLET_FRICTION_PER_S := 4.0  # small: a ball that comes fast stops there soon
const STEP_M := 0.1  # nothing is crossed between two pictures
const HELP_PER_M := 0.5  # towards the road, for a ball that already goes about this way
const HELP_ANGLE_DEG := 40.0
const BOUNCE := 0.3
const FIRST_TURN := Vector3(0.5, 0.2, 0.5)  # shows the ribbon

## m/s, x and z.
var speed := Vector2.ZERO

var _places: HomePlaces
var _place := Vector2.ZERO  # x, z
var _wanted := Vector2.ZERO  # the speed that the finger alone would give: the edges do not turn it
var _turn := Basis.from_euler(FIRST_TURN)
var _way: Curve3D  # while it rolls by itself
var _at_m := 0.0
var _from_m := 0.0
var _since_s := 0.0
var _way_s := 0.0


func begin(places: HomePlaces) -> void:
	_places = places
	var ring := places.get_ring()
	_place = Vector2(ring.x, ring.z)
	_put()


func look(id: String) -> void:
	material_override = Balls.get_look(id)


## travel_px: how far the finger went on the glass, in pixels of the phone. A ball that rolls by itself keeps its speed and obeys the finger again.
func push(travel_px: Vector2) -> void:
	_way = null
	speed = (speed + travel_px * PUSH_MPS_PER_PX).limit_length(MAX_MPS)
	_wanted = (_wanted + travel_px * PUSH_MPS_PER_PX).limit_length(MAX_MPS)


## To the foot of the mast. Called again on the way, it ends the way in this time.
func roll_to_islet(islet: String, duration_s: float) -> void:
	if not _way:
		_way = _places.make_way(_place, islet)
		_at_m = 0.0
	_from_m = _at_m
	_since_s = 0.0
	_way_s = duration_s


func get_way_m(islet: String) -> float:
	return _places.make_way(_place, islet).get_baked_length()


## x, z.
func get_place() -> Vector2:
	return _place


## The one where it is, its bridge not included. Empty elsewhere.
func get_islet() -> String:
	return _places.find_islet(_place)


func is_still() -> bool:
	return not _way and speed.length() < 0.1


func _process(delta: float) -> void:
	if _way:
		_follow(delta)
	elif speed != Vector2.ZERO:
		_slide(delta)


func _slide(delta: float) -> void:
	var steps := ceili(speed.length() * delta / STEP_M)
	for i in steps:
		_slide_once(delta / steps)
	if speed.length() < 0.02:
		speed = Vector2.ZERO
		_wanted = Vector2.ZERO
	_put()


func _slide_once(delta: float) -> void:
	var aim := _places.get_aim(_place, speed, _wanted) - _place
	var angle := speed.angle_to(aim)
	var is_helped := aim != Vector2.ZERO and absf(angle) < deg_to_rad(HELP_ANGLE_DEG)
	if is_helped:
		speed = speed.rotated(angle * (1.0 - exp(-HELP_PER_M * speed.length() * delta)))
	var friction := ISLET_FRICTION_PER_S if get_islet() else FRICTION_PER_S
	var kept := exp(-friction * delta)
	var wanted := _place + speed * (1.0 - kept) / friction
	speed *= kept
	_wanted *= kept
	_place = _places.keep_in(wanted)
	var out := (_place - wanted).normalized()
	if is_helped:  # it slides along the edge without being slowed down
		speed = speed.slide(out).normalized() * speed.length() if out else speed
	else:
		speed -= out * minf(speed.dot(out), 0.0) * (1.0 + BOUNCE)


func _follow(delta: float) -> void:
	_since_s += delta
	_at_m = lerpf(_from_m, _way.get_baked_length(), smoothstep(0.0, _way_s, _since_s))
	var before := _place
	var foot := _way.sample_baked(_at_m)
	_place = Vector2(foot.x, foot.z)
	speed = ((_place - before) / delta).limit_length(MAX_MPS)
	if _since_s >= _way_s:
		_way = null
		speed = Vector2.ZERO
		_wanted = Vector2.ZERO
	_put()


## It turns as much as it rolled.
func _put() -> void:
	var radius_m := _places.get_ball_radius(_place)
	var middle := _places.put_on_ground(_place) + Vector3.UP * radius_m
	var travel := (middle - global_position) * Vector3(1.0, 0.0, 1.0)
	if travel.length() > 0.0001 and is_visible_in_tree():
		_turn = (Basis(Vector3.UP.cross(travel.normalized()), travel.length() / radius_m) * _turn).orthonormalized()
	global_transform = Transform3D(_turn.scaled(Vector3.ONE * radius_m), middle)
