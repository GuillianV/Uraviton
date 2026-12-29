# Does what stands around the tutorial touch the path or hide it? Prints the numbers, then shows it from above.
# Copied into the game by espace/artiste/decor.py. Arguments: vue=x,z,metres to look from above, else the scene ends by itself. part=1/4: measure one object in four, from the second. temoin: adds a bush on the path, which must be found.
extends Node3D

const NEAR_M := 0.6  # half the length of path checked around each slice
const CAMERA_BACK_M := 7.0
const CAMERA_UP_M := 3.5
const AHEAD_M: Array[float] = [0.0, 4.0, 8.0, 12.0, 16.0]  # what the player must see: the ball, then the path before it
const TURNS_DEG: Array[float] = [-25.0, 0.0, 25.0]

var _level: Level


func _ready() -> void:
	_level = Level.open("res://niveaux/tutoriel.json")
	add_child(_level)
	var decor: Node = _level.get_node("Decor")
	if "temoin" in OS.get_cmdline_user_args():  # a bush on the path, to see that the measure finds it
		var bush: Node3D = load("res://art/objets/buisson.glb").instantiate()
		bush.name = "TEMOIN"
		bush.position = _level.roads[0].get_place(100.0)
		decor.add_child(bush)
	var bodies := decor.find_children("*", "CollisionObject3D", true, false).size() + decor.find_children("*", "CollisionShape3D", true, false).size()
	var triangles := 0
	var looks: Array[MeshInstance3D] = []
	looks.assign(decor.find_children("*", "MeshInstance3D", true, false))
	for look in looks:
		triangles += look.mesh.get_faces().size() / 3
	print("DECOR %d objets, %d triangles, %d contacts" % [looks.size(), triangles, bodies])
	var is_wrong := bodies > 0
	var part := 0
	var parts := 1
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("part="):
			part = int(argument.trim_prefix("part=").get_slice("/", 0))
			parts = int(argument.get_slice("/", 1))
		if argument.begins_with("vue="):
			looks.clear()  # the picture needs no numbers
	for i in range(part, looks.size(), parts):
		var look := looks[i]
		var gap := _get_gap(look)
		var hidden := _count_hidden(look)
		if gap < 0.3 or hidden:
			is_wrong = is_wrong or gap < 0.0 or hidden > 0
			print("%s %s : %.2f m du bord, %d regards cachés" % [look.get_parent().name, look.global_position.round(), gap, hidden])
	for thing in decor.get_children():
		if thing is not MeshInstance3D and _is_floating(thing, decor.ISLETS):
			is_wrong = true
			print("%s %s : son pied dépasse de l'îlot, 0 regards" % [thing.scene_file_path.get_file(), thing.position])
	print("DECOR %s" % ("À REVOIR" if is_wrong else "BON"))
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("vue="):
			var view := argument.trim_prefix("vue=").split_floats(",")
			var camera := Camera3D.new()
			camera.projection = Camera3D.PROJECTION_ORTHOGONAL
			camera.size = view[2]
			camera.position = Vector3(view[0], 60, view[1])
			camera.rotation_degrees.x = -90
			add_child(camera)
			camera.make_current()
			var sun := DirectionalLight3D.new()
			sun.rotation_degrees = Vector3(-60, 30, 0)
			add_child(sun)
			return
	get_tree().quit(1 if is_wrong else 0)


## All that is low must be above a piece of lawn, inside its rim.
func _is_floating(thing: Node3D, islets: Array) -> bool:
	for look: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		for corner in look.mesh.get_faces():
			var spot := look.global_transform * corner
			if spot.y > thing.position.y + 0.1:
				continue
			var is_held := false
			for islet: Array in islets:
				var flat: Vector3 = (spot - islet[0]).rotated(Vector3.UP, -deg_to_rad(islet[2]))
				is_held = is_held or (is_equal_approx(islet[0].y, thing.position.y) and Vector2(flat.x / islet[1].x, flat.z / islet[1].y).length() < 0.98)
			if not is_held:
				return true
	return false


## Metres between this thing and the outside of the edges, at the height of the path or above. Below 0: it is on the path.
func _get_gap(look: MeshInstance3D) -> float:
	var smallest := INF
	var faces := look.mesh.get_faces()
	for i in faces.size():
		var from := look.global_transform * faces[i]
		var to := look.global_transform * faces[i + 1 if i % 3 < 2 else i - 2]
		var steps := ceili(from.distance_to(to) / 0.4)
		for step in steps:
			var spot := from.lerp(to, float(step) / steps)
			for road in _level.roads:
				for slice in road.slices:
					var away := spot - slice.place
					if absf(away.x) > 14.0 or absf(away.z) > 14.0 or absf(away.dot(slice.way)) > NEAR_M or away.y < -0.6 or not slice.has_floor:
						continue
					smallest = minf(smallest, absf(away.dot(slice.right)) - slice.half_m - 0.6)
	return smallest


## Looks from the camera of the game to the ball and to the path ahead, every 2 m and in three directions.
func _count_hidden(look: MeshInstance3D) -> int:
	var solid := look.mesh.generate_triangle_mesh()
	var inside := look.global_transform.affine_inverse()
	var hidden := 0
	for road in _level.roads:
		var at_m := 0.0
		while at_m < road.slices[-1].at_m:
			var ball := road.get_place(at_m) + Vector3.UP * Level.BALL_RADIUS_M
			if ball.distance_to(look.global_position) < 45.0:
				var way := road.slices[road.find_slice(at_m)].way
				for degrees in TURNS_DEG:
					var eye := ball - way.rotated(Vector3.UP, deg_to_rad(degrees)) * CAMERA_BACK_M + Vector3.UP * CAMERA_UP_M
					for ahead_m in AHEAD_M:
						var seen := road.get_place(minf(at_m + ahead_m, road.slices[-1].at_m)) + Vector3.UP * 0.3
						if solid.intersect_segment(inside * eye, inside * seen):
							hidden += 1
			at_m += 2.0
	return hidden
