# The ball: each movement of the finger pushes it, relative to the camera. A still finger does nothing.
extends RigidBody3D

const RADIUS_M := 0.5
const SMALLEST_AIM_MPS := 0.01
const STEEPEST_WALL_NORMAL := 0.3  # height of the normal of a contact: under this it is a wall, over this a floor or an edge
const STEEPEST_HIT_NORMAL := 0.7  # the top edge of a wall can be hit too; over this the ball lands
const FINGER_MEMORY_S := 0.3  # longer than a quick gesture: its end often slides back a little
const NEW_GESTURE_S := 0.06  # a finger that slides is never still so long, even with few images per second
const CLEAR_WAY_PX := 10.0  # the first pixels of a gesture point anywhere: after these, nearly always within 15 degrees of its way
const LONGEST_HOLD_S := 0.05
const NEW_HIT_AFTER_S := 0.1  # without touching that wall: a ball that rolls along it hits it once
const SAME_WALL_COS := 0.9

## Once for each hit against a wall or a block. normal: from the wall to the ball. lost_mps: the change of speed along it.
signal wall_hit(place: Vector3, normal: Vector3, lost_mps: float)

@export var settings: DrivingSettings
@export var camera: Camera3D

## Pixels of the screen in one pixel of the phone, the unit of the web pages: 2 or 3 on most phones.
var screen_density := DisplayServer.screen_get_scale()

## The way that the finger asked for, on the ground plane. A bounce turns the ball, never the aim. Only the camera reads it.
var aim := Vector3.ZERO
var since_pull_s := INF
var since_finger_s := INF
## The last pixels of the finger, forgotten little by little: which way it slides, without its trembling. Zero between two gestures.
var finger_way := Vector2.ZERO
## Set by the camera between two gestures: the next one can push in two ways far apart, and only its own way on the screen will tell which.
var is_way_unclear := false
## The first pixels of such a gesture wait here, some hundredths of a second, to push the right way all together.
var is_holding := false

var _waiting_travel := Vector2.ZERO
var _held_travel := Vector2.ZERO
var _held_s := 0.0
var _coming_push := Vector3.ZERO  # what the finger gave and the ball has not taken yet: a heavy ball takes it slowly
var _sent := Vector3.ZERO  # the speed on the ground plane before the last step: a wall already changed the present one
var _sent_up_mps := 0.0
var _walls: Array[Dictionary] = []  # touched lately, two in a corner: {normal, since_s}
var _deaf_s := 0.0
var _finger_places := {}  # the last place of each finger on the screen, by its number
var _to_window := Transform2D.IDENTITY  # when these places were written


func _ready() -> void:
	gravity_scale = settings.gravity_factor


## event.relative is wrong with two fingers in a browser: Godot counts it from the place of the other finger.
func _unhandled_input(event: InputEvent) -> void:
	_follow_screen()
	if event is InputEventScreenTouch:
		if event.pressed:
			_finger_places[event.index] = event.position
		else:
			_finger_places.erase(event.index)
	elif event is InputEventScreenDrag:
		push((event.position - _finger_places.get(event.index, event.position)) * _get_phone_scale())
		_finger_places[event.index] = event.position


## The screen was folded or turned under a finger: the same place on the glass has other numbers in the game, and that is not a gesture.
func _follow_screen() -> void:
	var to_window := get_viewport().get_final_transform()
	if to_window == _to_window:
		return
	for finger: int in _finger_places:
		_finger_places[finger] = to_window.affine_inverse() * (_to_window * _finger_places[finger])
	_to_window = to_window


## The game is always 390 wide, the phone is not: the same gesture must push the same on both.
func _get_phone_scale() -> float:
	return get_viewport().get_final_transform().get_scale().x / screen_density


## The only door to move the ball, for the finger and for the robot. travel is in pixels of the phone.
func push(travel: Vector2) -> void:
	if _deaf_s <= 0.0:
		_waiting_travel += travel


## The game is over: the finger does nothing more, until go_to.
func ignore_finger() -> void:
	_deaf_s = INF
	_waiting_travel = Vector2.ZERO
	_held_travel = Vector2.ZERO
	_coming_push = Vector3.ZERO


func go_to(place: Vector3) -> void:
	global_transform = Transform3D(Basis.IDENTITY, place)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	aim = Vector3.ZERO
	since_pull_s = INF
	since_finger_s = INF
	finger_way = Vector2.ZERO
	is_way_unclear = false
	is_holding = false
	_waiting_travel = Vector2.ZERO
	_held_travel = Vector2.ZERO
	_coming_push = Vector3.ZERO
	_sent = Vector3.ZERO
	_sent_up_mps = 0.0
	_walls.clear()
	_deaf_s = settings.deaf_after_fall_s
	reset_physics_interpolation()


## What the ball rolls on: the name of the file of its material, without a floor "".
func get_floor_material() -> String:
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	for contact in state.get_contact_count():
		var body := state.get_contact_collider_object(contact) as CollisionObject3D
		if not body or state.get_contact_local_normal(contact).y < STEEPEST_HIT_NORMAL:
			continue
		if body.get_parent() is Level and body.name == "Chemin":
			return body.get_parent().get_matter(global_position)
		var shape: Node = body.shape_owner_get_owner(body.shape_find_owner(state.get_contact_collider_shape(contact)))
		if not shape.has_node("Dessin"):
			continue  # the top of the mast
		return shape.get_node("Dessin").mesh.surface_get_material(0).resource_path.get_file().get_basename()
	return ""


func _physics_process(delta: float) -> void:
	_deaf_s -= delta
	since_pull_s = 0.0 if _waiting_travel.y > absf(_waiting_travel.x) else since_pull_s + delta
	since_finger_s = 0.0 if _waiting_travel else since_finger_s + delta
	finger_way = finger_way * exp(-delta / FINGER_MEMORY_S) + _waiting_travel if since_finger_s < NEW_GESTURE_S else Vector2.ZERO
	_held_s = _held_s + delta if _held_travel else 0.0
	_held_travel += _waiting_travel
	_waiting_travel = Vector2.ZERO
	is_holding = is_way_unclear and _held_travel != Vector2.ZERO and finger_way.length() < CLEAR_WAY_PX and _held_s < LONGEST_HOLD_S
	var travel := Vector3.ZERO
	if _held_travel and not is_holding:
		travel = Vector3(_held_travel.x, 0.0, _held_travel.y).rotated(Vector3.UP, camera.get_push_heading())
		_held_travel = Vector2.ZERO

	var before := _bounce(Vector3(linear_velocity.x, 0.0, linear_velocity.z))
	_tell_hit(before, delta)
	var wanted := _coming_push + travel * settings.push_mps_per_pixel
	var push_mps := wanted.limit_length(settings.max_push_mps) - _coming_push
	_coming_push += push_mps * (1.0 - settings.push_direct_part)
	var taken := _coming_push * (1.0 - exp(-delta / maxf(settings.push_spread_s, 0.001)))
	_coming_push -= taken
	taken += push_mps * settings.push_direct_part
	var limit := maxf(settings.max_speed_mps, before.length())
	var pushed := (before + _turn(taken, before)).limit_length(limit)
	var rolling := (pushed * exp(-settings.drag_per_s * delta)).move_toward(Vector3.ZERO, settings.rolling_brake_mps2 * delta)
	linear_velocity = Vector3(rolling.x, linear_velocity.y, rolling.z)
	angular_velocity = Vector3.UP.cross(rolling) / RADIUS_M
	aim = (aim + travel * settings.camera_aim_mps_per_pixel).limit_length(maxf(rolling.length(), SMALLEST_AIM_MPS))
	_sent = rolling
	_sent_up_mps = linear_velocity.y


## Only tells: it changes nothing in the driving. Two new walls touched at the same step make one hit, the strongest.
func _tell_hit(speed: Vector3, delta: float) -> void:
	var change := speed - _sent + Vector3.UP * (linear_velocity.y - _sent_up_mps)
	for wall in _walls:
		wall.since_s += delta
	_walls = _walls.filter(func(wall: Dictionary) -> bool: return wall.since_s <= NEW_HIT_AFTER_S)
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	var strongest := -1
	var lost_mps := 0.0
	for contact in state.get_contact_count():
		var normal := state.get_contact_local_normal(contact)
		if absf(normal.y) >= STEEPEST_HIT_NORMAL:
			continue
		var known := _walls.find_custom(func(wall: Dictionary) -> bool: return normal.dot(wall.normal) > SAME_WALL_COS)
		if known >= 0:
			_walls[known].since_s = 0.0
			continue
		_walls.append({"normal": normal, "since_s": 0.0})
		if change.dot(normal) > lost_mps:
			strongest = contact
			lost_mps = change.dot(normal)
	if strongest >= 0:
		wall_hit.emit(state.get_contact_local_position(strongest), state.get_contact_local_normal(strongest), lost_mps)


## The part of a push that goes sideways to the ball is made stronger or weaker. A slow ball goes where it is pushed.
func _turn(push_mps: Vector3, speed: Vector3) -> Vector3:
	if speed.is_zero_approx():
		return push_mps
	var along := push_mps.project(speed)
	var strength := lerpf(1.0, settings.turn_strength, minf(speed.length() / settings.turn_full_from_mps, 1.0))
	return along + (push_mps - along) * strength


## A wall gives back more than the physics engine does, and more to a fast ball. Floors and edges keep the bounce of the engine.
func _bounce(speed: Vector3) -> Vector3:
	var state := PhysicsServer3D.body_get_direct_state(get_rid())
	for contact in state.get_contact_count():
		var normal := state.get_contact_local_normal(contact)
		if absf(normal.y) > STEEPEST_WALL_NORMAL:
			continue
		normal = Vector3(normal.x, 0.0, normal.z).normalized()
		var hit_mps := -_sent.dot(normal)
		if hit_mps <= 0.0:
			continue
		var strength := settings.wall_bounce * lerpf(settings.wall_bounce_slow_part, 1.0, minf(hit_mps / settings.wall_bounce_full_from_mps, 1.0))
		speed += normal * (hit_mps * strength - speed.dot(normal))
		_coming_push -= normal * minf(_coming_push.dot(normal), 0.0)  # what was left of the push would stop the bounce
	return speed
