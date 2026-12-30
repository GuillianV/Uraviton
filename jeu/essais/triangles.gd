# The solid triangles of the level, then those of its lawn, which makes the ball fall, one a line: is the track the same elsewhere? Then compare two versions with deux_traces.py
# godot --headless --path COPY/jeu res://essais/triangles.tscn -- /tmp/after.txt
extends Node
func _ready() -> void:
	var game: Node = load("res://principal.tscn").instantiate()
	game.level_path = "res://niveaux/tutoriel.json"
	add_child(game)
	await get_tree().process_frame
	await get_tree().physics_frame
	var out := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for node in game.find_children("*", "CollisionShape3D", true, false):
		if node.shape is ConcavePolygonShape3D:
			var faces: PackedVector3Array = node.shape.get_faces()
			for i in range(0, faces.size(), 3):
				var line := str(node.get_path()).replace(" ", "_")
				for k in 3:
					var p: Vector3 = node.global_transform * faces[i + k]
					line += " %.6f %.6f %.6f" % [p.x, p.y, p.z]
				out.store_line(line)
	var lawn: TriangleMesh = game.level._lawn
	var faces := lawn.get_faces() if lawn else PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var line := "PELOUSE"
		for k in 3:
			line += " %.6f %.6f %.6f" % [faces[i + k].x, faces[i + k].y, faces[i + k].z]
		out.store_line(line)
	print("pelouse : %d triangles" % (faces.size() / 3))
	out.close()
	get_tree().quit(0)
