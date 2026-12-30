# Proof that the counter of Godot 4.8 forgets the copies: 1, 10 then 100 oaks give the same number.
# xvfb-run -a godot --path jeu --rendering-method gl_compatibility -s "$PWD/espace/artiste/compteur.gd"
extends SceneTree
func _init(): _go.call_deferred()
func _go():
	root.size = Vector2i(400, 400)
	var cam = Camera3D.new(); root.add_child(cam); cam.position = Vector3(0, 0, 30); cam.current = true
	var m = load("res://art/objets/chene.glb").instantiate().find_children("*", "MeshInstance3D", true, false)[0].mesh
	for count in [1, 10, 100]:
		var mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = m; mm.instance_count = count
		for i in count: mm.set_instance_transform(i, Transform3D(Basis(), Vector3((i % 10) - 5, i / 10 - 5, 0)))
		var q = MultiMeshInstance3D.new(); q.multimesh = mm; q.lod_bias = 128; root.add_child(q)
		for k in 4: await process_frame
		print("RES exemplaires=", count, " triangles annoncés=", RenderingServer.viewport_get_render_info(root.get_viewport_rid(), 0, 1), " attendu=", 1916 * count)
		q.queue_free()
	quit()
