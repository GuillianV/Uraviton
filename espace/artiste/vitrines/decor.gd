# The ground, the sky and the things together, on the level of the example, seen by the real camera behind the real ball.
# One second for each place: start, fork, bend, second bend, jump, end. To look at, not to play.
extends Node3D

const PLACES: Array[String] = ["depart", "12", "30", "66", "120", "150"]
const SHOWN_S := 1.0

var _level: Level
var _game: Node3D
var _shown := -1
var _time_s := 0.0


func _ready() -> void:
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = "res://parcours/exemple.json"
	add_child(_game)
	_level = _game.level
	_game.get_node("Bille").freeze = true
	# Along the first straight line
	_add_islet(Vector3(-8.4, -0.7, -13), 3.6)
	_put("chene", Vector3(-8.9, -0.7, -13.4), 40)
	_put("buisson", Vector3(-6.6, -0.7, -10.9), 20)
	_add_islet(Vector3(8.2, -0.7, -28), 3.8)
	_put("sapin", Vector3(8.6, -0.7, -29), 0)
	_put("sapin", Vector3(6.4, -0.7, -26.4), 130, 0.75)
	_put("rocher", Vector3(8.9, -0.7, -25.7), 200, 0.8)
	# The fork: the shortcut goes to the right
	_add_islet(Vector3(5.6, -0.4, -19.6), 1.6)
	_put("../ile/souche_creuse", Vector3(5.6, -0.4, -19.6), 0, 0.8)
	# The first bend, to the right
	_add_islet(Vector3(-3.4, -0.5, -45.0), 8.0)
	for degrees: float in [38.0, 56.0, 74.0]:
		_put_facing("cloture", Vector3(9, 0, -31), 13.6, degrees, -0.5)
	_put("sapin", Vector3(-7.8, -0.5, -45.5), 60)
	_put("chene", Vector3(-3.6, -0.5, -48.6), 10)
	_put("sapin", Vector3(1.4, -0.5, -50.4), 200, 0.85)
	_put("buisson", Vector3(-8.2, -0.5, -40.9), 100)
	# The second bend
	_add_islet(Vector3(52.0, 1.9, -44.0), 6.4)
	for degrees: float in [106.0, 131.0, 156.0]:
		_put_facing("cloture", Vector3(42, 0, -34), 10.0, degrees, 2.0)
	_put("rocher", Vector3(55.4, 1.9, -46.0), 30, 1.2)
	_put("buisson", Vector3(51.4, 1.9, -48.0), 0)
	# The jump, then the end
	for side: float in [-1.0, 1.0]:
		_add_islet(Vector3(48 + side * 6.0, 2.3, 35.4), 2.4)
		_put("cloture_cassee", Vector3(48 + side * 6.0, 2.3, 35.4), 0.0 if side > 0.0 else 180.0)
	_add_islet(Vector3(48, 1.0, 67.6), 5.4)
	for x: float in [44.8, 48.6, 52.4]:
		_put("cloture", Vector3(x - 0.6, 1.0, 64.6 if x == 48.6 else 65.4), 180.0)
	_put("chene", Vector3(51.0, 1.0, 69.4), 90, 0.9)
	_put("sapin", Vector3(45.4, 1.0, 69.0), 0, 0.9)


func _physics_process(delta: float) -> void:
	var wanted := mini(int(_time_s / SHOWN_S), PLACES.size() - 1)
	_time_s += delta
	if wanted == _shown:
		return
	_shown = wanted
	var road := _level.roads[0]
	var at_m := float(PLACES[wanted])
	_game.get_node("Bille").go_to(road.get_place(at_m) + Vector3.UP * Level.BALL_RADIUS_M)
	_game.get_node("Camera").place_behind(road.slices[road.find_slice(at_m)].get_heading())


func _put(thing: String, place: Vector3, degrees: float, size := 1.0) -> void:
	var node: Node3D = load("res://art/objets/%s.glb" % thing).instantiate()
	add_child(node)
	node.position = place
	node.rotation_degrees.y = degrees
	node.scale = Vector3.ONE * size


## On a circle around middle, its face towards it. degrees: 0 on the left, 90 far ahead.
func _put_facing(thing: String, middle: Vector3, radius: float, degrees: float, height: float) -> void:
	var out := Vector3(-cos(deg_to_rad(degrees)), 0, -sin(deg_to_rad(degrees)))
	_put(thing, middle + out * radius + Vector3.UP * height, rad_to_deg(atan2(-out.x, -out.z)))


## A round piece of lawn on a cone of earth: what stands beside the path stands on it.
func _add_islet(place: Vector3, radius: float) -> void:
	var look := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = radius
	cone.bottom_radius = radius * 0.35
	cone.height = 0.8 + radius * 0.7
	cone.radial_segments = 20
	cone.rings = 1
	cone.material = load("res://vitrines/ilot.tres")
	look.mesh = cone
	look.position = place + Vector3.DOWN * cone.height / 2.0
	add_child(look)
