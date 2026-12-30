# The true triangles of the living island at the thirteen places of a real game (vitrines/poses.json), on one screen. Run by compter.py.
# Arguments after "--": width and height of the screen in real pixels, metres of width seen for 390 of the usual phone, file to write, sizes of squares (0: as the game groups them).
extends SceneTree


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var here: String = get_script().resource_path.get_base_dir()
	var triangles: GDScript = load(here + "/vitrines/triangles.gd")
	var given := OS.get_cmdline_user_args()
	root.size = Vector2i(given[0].to_int(), given[1].to_int())
	var isle: Node = load("res://art/ile_vivante.tscn").instantiate()
	root.add_child(isle)
	var path := MeshInstance3D.new()
	path.name = "Chemin"
	path.mesh = load("res://art/ile_vivante/chemin.res")
	isle.add_child(path)
	var camera := Camera3D.new()
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.far = 4000.0
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(35.0)) * given[2].to_float() / 844.0))
	root.add_child(camera)
	camera.make_current()
	for i in 10:
		await process_frame
	var parts: Array[Dictionary] = triangles.gather(isle)
	var poses: Array = JSON.parse_string(FileAccess.get_file_as_string(here + "/vitrines/poses.json"))
	var found := {}
	for side in given[4].split_floats(","):
		var plan := parts if side == 0.0 else _cut(parts, side)
		var places := []
		for p: Array in poses:
			camera.global_transform = Transform3D(Basis(Quaternion(p[7], p[8], p[9], p[10]).normalized()), Vector3(p[4], p[5], p[6]))
			places.append(triangles.count(plan, camera, root.size.x))
		found[str(int(side))] = places
	FileAccess.open(given[3], FileAccess.WRITE).store_string(JSON.stringify(found))
	quit()


## The same things in squares of another size: what the count would be. Grass, ground and path stay as they are.
func _cut(parts: Array[Dictionary], side: float) -> Array[Dictionary]:
	var cut: Array[Dictionary] = []
	for part in parts:
		if "look" not in part or part.name in ["Herbe", "Papillons"]:
			cut.append(part)
			continue
		var squares := {}
		for i in part.copies:
			var place: Transform3D = part.look.global_transform * part.look.multimesh.get_instance_transform(i)
			var box: AABB = place * part.mesh.get_aabb()
			var key := Vector2i(floori(place.origin.x / side), floori(place.origin.z / side))
			if key not in squares:
				squares[key] = part.duplicate()
				squares[key].merge({"copies": 0, "box": box}, true)
			squares[key].copies += 1
			squares[key].box = squares[key].box.merge(box)
		cut.append_array(squares.values())
	return cut
