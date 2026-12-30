# The ball of the home island. The finger pushes it on the grass and over the bridge, never in the water; once on the islet, or when it is asked to, it rolls by itself to the mast, and back.
# Nothing here touches the ball of the game: this one is only a picture.
class_name HomeBall
extends MeshInstance3D

signal arrived(islet: String)  # pushed there by the finger

const PUSH_MPS_PER_PX := 0.0975  # px: of the phone
const MAX_MPS := 20.0
const FRICTION_PER_S := 1.2
const STEP_M := 0.1  # nothing is crossed between two pictures
const HELP_PER_M := 0.5  # towards the road, for a ball that already goes about this way
const HELP_ANGLE_DEG := 40.0
const BOUNCE := 0.3
const FIRST_TURN := Vector3(0.5, 0.2, 0.5)  # shows the ribbon

## m/s, x and z. Zero on the road.
var speed := Vector2.ZERO

var _places: HomePlaces
var _place := Vector2.ZERO  # x, z
var _turn := Basis.from_euler(FIRST_TURN)
var _road: Curve3D  # null while the finger can push
var _islet := ""  # where the road goes
var _from_radius_m := 0.0
var _from_mps := 0.0
var _at_m := 0.0
var _from_m := 0.0
var _to_m := 0.0
var _since_s := 0.0
var _way_s := 0.0


func begin(places: HomePlaces) -> void:
	_places = places
	var ring := places.get_ring()
	_place = Vector2(ring.x, ring.z)
	_put(Vector3(_place.x, HomePlaces.GROUND_M, _place.y), HomePlaces.BALL_RADIUS_M)


func look(id: String) -> void:
	material_override = Balls.get_look(id)


## travel_px: how far the finger went on the glass, in pixels of the phone.
func push(travel_px: Vector2) -> void:
	if not _road:
		speed = (speed + travel_px * PUSH_MPS_PER_PX).limit_length(MAX_MPS)


## To the foot of the mast. Called again on the way, it ends the way in this time.
func roll_to_islet(islet: String, duration_s: float, from_mps := 0.0) -> void:
	if not _road:
		_road = _places.make_way(_place, islet)
		_islet = islet
		_from_radius_m = _places.get_ball_radius(_place)
		_at_m = 0.0
		speed = Vector2.ZERO
	_roll(_road.get_baked_length(), duration_s, from_mps)


## Back where it was when it left, or on its ring when it was no longer on the island. Nothing to do when it did not leave.
func roll_back(duration_s: float) -> void:
	if not _road:
		return
	if not _places.is_on_land(_place):
		var foot := _road.sample_baked(_at_m)
		_road = _places.roads[_islet]
		_at_m = _road.get_closest_offset(foot)
		_from_radius_m = HomePlaces.BALL_RADIUS_M
		var ring := _places.get_ring()
		_place = Vector2(ring.x, ring.z)
	_roll(0.0, duration_s)


func get_way_m(islet: String) -> float:
	return _places.make_way(_place, islet).get_baked_length()


func is_still() -> bool:
	return speed.length() < 0.1 and _at_m == _to_m


func _roll(to_m: float, duration_s: float, from_mps := 0.0) -> void:
	_from_mps = from_mps
	_from_m = _at_m
	_to_m = to_m
	_since_s = 0.0
	_way_s = duration_s


func _process(delta: float) -> void:
	if _road:
		_follow(delta)
	elif speed != Vector2.ZERO:
		_slide(delta)


func _slide(delta: float) -> void:
	var steps := ceili(speed.length() * delta / STEP_M)
	for i in steps:
		_slide_once(delta / steps)
	if speed.length() < 0.02:
		speed = Vector2.ZERO
	_put(_places.put_on_ground(_place), _places.get_ball_radius(_place))
	var islet := _places.find_islet(_place)
	if islet:
		arrived.emit(islet)


func _slide_once(delta: float) -> void:
	if _places.find_islet(_place):
		return
	var angle := speed.angle_to(_places.get_aim(_place) - _place)
	var is_helped := absf(angle) < deg_to_rad(HELP_ANGLE_DEG)
	if is_helped:
		speed = speed.rotated(angle * (1.0 - exp(-HELP_PER_M * speed.length() * delta)))
	var kept := exp(-FRICTION_PER_S * delta)
	var wanted := _place + speed * (1.0 - kept) / FRICTION_PER_S
	speed *= kept
	_place = _places.keep_in(wanted)
	var out := (_place - wanted).normalized()
	if is_helped:  # it slides along the edge without being slowed down
		speed = speed.slide(out).normalized() * speed.length() if out else speed
	else:
		speed -= out * minf(speed.dot(out), 0.0) * (1.0 + BOUNCE)


func _follow(delta: float) -> void:
	_since_s += delta
	var part := minf(_since_s / _way_s, 1.0)
	var way_m := _to_m - _from_m
	var first_m := clampf(_from_mps * _way_s, 0.0, 3.0 * absf(way_m))  # it leaves at the speed it had, and never goes past the end
	_at_m = _from_m + way_m * smoothstep(0.0, 1.0, part) + first_m * part * (1.0 - part) * (1.0 - part)
	if _since_s >= _way_s:
		_at_m = _to_m
	var share := _at_m / _road.get_baked_length()
	_put(_road.sample_baked(_at_m), lerpf(_from_radius_m, HomePlaces.BALL_RADIUS_ON_ISLET_M, share))
	if _at_m == 0.0 and _to_m == 0.0:
		_road = null


## foot: where it touches the ground. It turns as much as it rolled.
func _put(foot: Vector3, radius_m: float) -> void:
	var middle := foot + Vector3.UP * radius_m
	var travel := (middle - global_position) * Vector3(1.0, 0.0, 1.0)
	if travel.length() > 0.0001 and is_visible_in_tree():
		_turn = (Basis(Vector3.UP.cross(travel.normalized()), travel.length() / radius_m) * _turn).orthonormalized()
	global_transform = Transform3D(_turn.scaled(Vector3.ONE * radius_m), middle)
