# The ball of the home island. The finger pushes it on the flat ground and it cannot leave it; it also rolls by itself along the road to the islet, and back.
# Nothing here touches the ball of the game: this one is only a picture.
class_name HomeBall
extends MeshInstance3D

const PUSH_MPS_PER_PX := 0.04  # px: of a screen 390 wide
const MAX_MPS := 6.0
const FRICTION_PER_S := 1.5
const BOUNCE := 0.3
const FIRST_TURN := Vector3(0.5, 0.2, 0.5)  # shows the ribbon

## m/s, x and z. Zero on the road.
var speed := Vector2.ZERO

var _places: HomePlaces
var _place := Vector2.ZERO  # x, z
var _turn := Basis.from_euler(FIRST_TURN)
var _road: Curve3D  # null while the finger can push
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


## travel_px: how far the finger went on the screen.
func push(travel_px: Vector2) -> void:
	if not _road:
		speed = (speed + travel_px * PUSH_MPS_PER_PX).limit_length(MAX_MPS)


## To the foot of the mast. Called again on the way, it ends the way in this time.
func roll_to_islet(duration_s: float) -> void:
	if not _road:
		_road = _places.make_way(_place)
		_at_m = 0.0
		speed = Vector2.ZERO
	_roll(_road.get_baked_length(), duration_s)


## Back where it was when it left. Nothing to do when it did not leave.
func roll_back(duration_s: float) -> void:
	if _road:
		_roll(0.0, duration_s)


func get_way_m() -> float:
	return (_road if _road else _places.make_way(_place)).get_baked_length() - _at_m


func is_still() -> bool:
	return speed.length() < 0.1 and _at_m == _to_m


func _roll(to_m: float, duration_s: float) -> void:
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
	var kept := exp(-FRICTION_PER_S * delta)
	var wanted := _place + speed * (1.0 - kept) / FRICTION_PER_S
	speed *= kept
	_place = _places.keep_in(wanted)
	var out := (_place - wanted).normalized()
	speed -= out * minf(speed.dot(out), 0.0) * (1.0 + BOUNCE)
	if speed.length() < 0.02:
		speed = Vector2.ZERO
	_put(Vector3(_place.x, HomePlaces.GROUND_M, _place.y), HomePlaces.BALL_RADIUS_M)


func _follow(delta: float) -> void:
	_since_s += delta
	_at_m = lerpf(_from_m, _to_m, smoothstep(0.0, _way_s, _since_s))
	if _since_s >= _way_s:
		_at_m = _to_m
	var share := _at_m / _road.get_baked_length()
	_put(_road.sample_baked(_at_m), lerpf(HomePlaces.BALL_RADIUS_M, HomePlaces.BALL_RADIUS_ON_ISLET_M, share))
	if _at_m == 0.0 and _to_m == 0.0:
		_road = null


## foot: where it touches the ground. It turns as much as it rolled.
func _put(foot: Vector3, radius_m: float) -> void:
	var middle := foot + Vector3.UP * radius_m
	var travel := (middle - global_position) * Vector3(1.0, 0.0, 1.0)
	if travel.length() > 0.0001 and is_visible_in_tree():
		_turn = (Basis(Vector3.UP.cross(travel.normalized()), travel.length() / radius_m) * _turn).orthonormalized()
	global_transform = Transform3D(_turn.scaled(Vector3.ONE * radius_m), middle)
