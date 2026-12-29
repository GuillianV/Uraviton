# A draft level read from a JSON file, inside a copy of the game: floors, walls, relays. Only to measure; the real format is the developer's.
# {"start": [x, h, z, heading_deg], "relays": [[x, h, z, heading_deg, reach], ...], "pieces": [{"kind": "sol"|"mur", "mat": "herbe", "a": [x, h, z], "b": [x, h, z], "w": width, "t": thickness}]}
# A piece goes from a to b, seen at its top, w wide.
extends "res://regles/partie.gd"

var data := {}
var relay: Array


func _enter_tree() -> void:
	var file := "res://essai.json"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("monde="):
			file = argument.trim_prefix("monde=")
	data = JSON.parse_string(FileAccess.get_file_as_string(file))
	var old := get_node_or_null("Terrain")
	if old:
		remove_child(old)
		old.free()
		var ground := Node3D.new()
		ground.name = "Terrain"
		add_child(ground)
		for title in ["Sols", "Murs"]:
			var body := StaticBody3D.new()
			body.name = title
			body.physics_material_override = PhysicsMaterial.new()
			ground.add_child(body)
		for piece: Dictionary in data.pieces:
			_add(ground.get_node("Murs" if piece.kind == "mur" else "Sols"), piece)
	relay = data.start
	$Bille.position = Vector3(relay[0], relay[1] + 0.5, relay[2])


func _add(body: Node, piece: Dictionary) -> void:
	var a := Vector3(piece.a[0], piece.a[1], piece.a[2])
	var b := Vector3(piece.b[0], piece.b[1], piece.b[2])
	var back := (a - b).normalized()
	var right := Vector3.UP.cross(back).normalized()
	var turn := Basis(right, back.cross(right), back)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(piece.w, piece.t, a.distance_to(b))
	shape.transform = Transform3D(turn, (a + b) / 2.0 - turn.y * piece.t / 2.0)
	shape.name = piece.get("name", "p")
	body.add_child(shape, true)
	var drawing := MeshInstance3D.new()
	drawing.name = "Dessin"
	drawing.mesh = BoxMesh.new()
	drawing.mesh.size = shape.shape.size
	drawing.mesh.material = load("res://art/matieres/%s.tres" % piece.mat)
	shape.add_child(drawing)


func _physics_process(delta: float) -> void:
	super(delta)
	var place: Vector3 = $Bille.global_position
	for each: Array in data.get("relays", []):
		if Vector2(place.x - each[0], place.z - each[2]).length() < each[4] and data.relays.find(each) > data.relays.find(relay):
			relay = each


func _go_to_start() -> void:
	_ball.go_to(Vector3(relay[0], relay[1] + 0.5, relay[2]))
	_camera.place_behind(deg_to_rad(relay[3]))
