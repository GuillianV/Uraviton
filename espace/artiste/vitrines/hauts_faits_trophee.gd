# One golden trophy, about 1 m high: what the ball did, on a round foot of dark wood. For the pictures of docs/artiste/hauts_faits only.
extends RefCounted

const GOLD := Color("ffc21f")
const FOOT_M := 0.2
const THING := Vector2(0.62, 0.52)  # room for the thing: width, height
const BALL_M := 0.2


static func make(file: String, ball_look: String) -> Node3D:
	var trophy := Node3D.new()
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.roughness = 0.32
	gold.metallic_specular = 0.8
	gold.emission_enabled = true
	gold.emission = Color(0.30, 0.15, 0.0)
	for step: Vector3 in [Vector3(0.37, 0.12, 0.06), Vector3(0.31, 0.08, 0.16)]:  # radius, height, middle
		var foot := CylinderMesh.new()
		foot.top_radius = step.x * 0.96
		foot.bottom_radius = step.x
		foot.height = step.y
		_add(trophy, foot, make_wood(Color("5b3a26")), Transform3D(Basis.IDENTITY, Vector3.UP * step.z))
	var model: Node3D = load("res://art/%s.glb" % file).instantiate()
	var part: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var box := part.transform * part.mesh.get_aabb()
	var size := minf(THING.x / maxf(box.size.x, box.size.z), THING.y / box.size.y)
	var place := Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0.0, FOOT_M - box.position.y * size, 0.0)) * part.transform
	_add(trophy, part.mesh, gold, place)
	var top := Vector3(0, -INF, 0)
	for point in part.mesh.get_faces():
		if (place * point).y > top.y:
			top = place * point
	model.free()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	var turned := Basis.from_euler(Vector3(0.5, 0.5, 0.25)).scaled(Vector3.ONE * BALL_M * 2.0)
	_add(trophy, ball, gold if ball_look == "or" else load("res://art/boules/rouge.tres"), Transform3D(turned, top + Vector3.UP * BALL_M * 0.93))
	return trophy


static func make_wood(colour: Color) -> StandardMaterial3D:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = colour
	wood.roughness = 0.9
	return wood


static func _add(parent: Node3D, mesh: Mesh, paint: Material, place: Transform3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = paint
	part.transform = place
	parent.add_child(part)
