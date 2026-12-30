# The true number of triangles in a picture. The counter of Godot forgets the copies of a model that has levels of detail.
# The level of detail is chosen as Godot 4.8 does: by the distance to the box of the whole group. Checked by sondes/compte.gd.
# Slow the first time (reads every mesh back from the graphics card): never during a measure.
extends RefCounted

var _surfaces := {}  # mesh -> for each surface [triangles, [[edge length, triangles] of each level]]


## x: true triangles. y: what the counter of Godot should say. z: drawings.
func count(nodes: Array[Node], camera: Camera3D, width_px: float) -> Vector3i:
	var from := camera.global_position
	var planes := camera.get_frustum()
	var spread := 2.0 * tan(deg_to_rad(camera.fov) / 2.0)  # the camera keeps its width
	var sum := Vector3i.ZERO
	for node: GeometryInstance3D in nodes:
		var many := node as MultiMeshInstance3D
		var mesh: Mesh = many.multimesh.mesh if many else (node as MeshInstance3D).mesh
		if not mesh or not node.is_visible_in_tree():
			continue
		var own := node.custom_aabb if node.custom_aabb.has_volume() else node.get_aabb()
		var box := (node.global_transform * own).grow(node.extra_cull_margin)
		var to_middle := from.distance_to(box.get_center())
		if to_middle < node.visibility_range_begin or (node.visibility_range_end > 0.0 and to_middle > node.visibility_range_end) or not _is_seen(box, planes):
			continue
		var copies := 1
		if many:
			copies = many.multimesh.visible_instance_count if many.multimesh.visible_instance_count >= 0 else many.multimesh.instance_count
		var distance := Vector3.ZERO.max(box.position - from).max(from - box.end).length()
		for surface: Array in _get_surfaces(mesh):
			var triangles: int = surface[0]
			for level: Array in surface[1]:
				if distance <= 0.0 or level[0] * node.lod_bias / (distance * spread) > 1.0 / width_px:
					break
				triangles = level[1]
			sum += Vector3i(triangles * copies, triangles if surface[1] else triangles * copies, 1)
	return sum


func _is_seen(box: AABB, planes: Array[Plane]) -> bool:
	for plane in planes:
		if plane.is_point_over(box.get_support(-plane.normal)):
			return false
	return true


func _get_surfaces(mesh: Mesh) -> Array:
	if mesh not in _surfaces:
		var found := []
		for i in mesh.get_surface_count():
			var data := RenderingServer.mesh_get_surface(mesh.get_rid(), i)
			var index_bytes := 2 if data.vertex_count <= 65536 else 4
			var levels: Array = data.get("lods", []).map(func(level: Dictionary) -> Array: return [level.edge_length, level.index_data.size() / index_bytes / 3])
			found.append([(data.index_count if data.get("index_count", 0) else data.vertex_count) / 3, levels])
		_surfaces[mesh] = found
	return _surfaces[mesh]
