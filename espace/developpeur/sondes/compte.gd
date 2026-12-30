# Is banc/compte.gd right? Its « what the counter of Godot should say » against that counter, at the places of cases_poses.json, in the real game.
# In a copy of jeu/ with banc/compte.gd as mesure_compte.gd, this file as sonde_compte.gd and cases_poses.json:
# xvfb-run -a -s "-screen 0 2600x2000x24" godot --rendering-method gl_compatibility --path COPIE -s res://sonde_compte.gd
extends SceneTree


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	var counter: RefCounted = load("res://mesure_compte.gd").new()
	var game: Node3D = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	root.add_child(game)
	game.set_physics_process(false)
	game.get_node("Bille").freeze = true
	var camera: Camera3D = game.get_node("Camera")
	camera.set_physics_process(false)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var nodes := game.find_children("*", "MeshInstance3D", true, false) + game.find_children("*", "MultiMeshInstance3D", true, false)
	for size: Vector2i in [Vector2i(1080, 1842), Vector2i(2451, 1357)]:
		root.size = size
		for i in 10:
			await process_frame
		var sum := Vector3i.ZERO
		var poses: Array = JSON.parse_string(FileAccess.get_file_as_string("res://cases_poses.json"))
		for pose: Array in poses:
			game.get_node("Bille").go_to(Vector3(pose[1], pose[2], pose[3]))
			camera.global_transform = Transform3D(Basis(Quaternion(pose[7], pose[8], pose[9], pose[10]).normalized()), Vector3(pose[4], pose[5], pose[6]))
			for i in 3:
				await process_frame
			var found: Vector3i = counter.count(nodes, camera, root.size.x)
			sum += found
			print("RES %s : vrais %d, attendu au compteur %d, compteur %d ; appels %d, compteur %d" % [root.size, found.x, found.y,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), found.z,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		print("RES %s : moyenne %d vrais triangles, %d appels" % [root.size, sum.x / poses.size(), sum.z / poses.size()])
	quit()
