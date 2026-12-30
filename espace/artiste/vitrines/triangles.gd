# True triangles in the view of a camera. The counter of Godot 4.8 (RENDER_TOTAL_PRIMITIVES_IN_FRAME) forgets the number of copies of a MultiMesh
# whose model has levels of detail: 100 oaks are counted as one (compteur.gd shows it). So the choice of Godot is done again here:
# distance from the camera to the box of the whole group, level of detail of that distance, times the copies. Shadows are not counted.
# The camera is read where the physics put it: no interpolation, or the count belongs to a place between two.

const PIXEL := 1.0  # rendering/mesh_lod/lod_change/threshold_pixels

static var _known := {}  # mesh -> [[triangles, [[edge length, triangles], ...]], ...], one per surface


## What can be drawn under this node: [{name, mesh, copies, places, bias, begin_m, end_m, box}]
static func gather(top: Node) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	for look: GeometryInstance3D in top.find_children("*", "GeometryInstance3D", true, false):
		var part := {"name": look.name.rstrip("0123456789"), "copies": 1, "places": [], "bias": look.lod_bias, "begin_m": look.visibility_range_begin, "end_m": look.visibility_range_end}
		if look is MultiMeshInstance3D and look.multimesh:
			var many: MultiMesh = look.multimesh
			part.mesh = many.mesh
			part.copies = many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
			part.look = look
		elif look is MeshInstance3D:
			part.mesh = look.mesh
		if look.is_visible_in_tree() and part.get("mesh"):
			part.box = look.global_transform * (look.custom_aabb if look.custom_aabb.has_volume() else look.get_aabb())
			parts.append(part)
	return parts


## [triangles, calls, {name: triangles}] of these parts, on a screen that many real pixels wide.
static func count(parts: Array[Dictionary], camera: Camera3D, width_px: float) -> Array:
	var planes := camera.get_frustum()
	var at := camera.global_position
	var wide := 2.0 / camera.get_camera_projection().x.x  # metres seen, 1 m ahead
	var triangles := 0
	var calls := 0
	var names := {}
	for part in parts:
		var box: AABB = part.box
		var to_middle := at.distance_to(box.get_center())
		if part.end_m > 0.0 and to_middle > part.end_m or part.begin_m > 0.0 and to_middle < part.begin_m or not _is_seen(box, planes):
			continue
		var away := at.distance_to(at.clamp(box.position, box.end))
		for surface: Array in _read(part.mesh):
			var drawn: int = _choose(surface, part.bias, away * wide, PIXEL / width_px) * part.copies
			triangles += drawn
			calls += 1
			names[part.name] = names.get(part.name, 0) + drawn
	return [triangles, calls, names]


## The same for what the current camera of a scene sees, in the size of its own window (or of the screen given by pixels=, see vivant.gd).
static func count_view(top: Node) -> Array:
	var view := top.get_viewport()
	return count(gather(top), view.get_camera_3d(), (view as Window).size.x / view.mesh_lod_threshold)


static func _choose(surface: Array, bias: float, reach: float, threshold: float) -> int:
	var drawn: int = surface[0]
	for level: Array in surface[1]:
		if reach <= 0.0 or level[0] * bias / reach > threshold:
			break
		drawn = level[1]
	return drawn


static func _is_seen(box: AABB, planes: Array[Plane]) -> bool:
	for plane in planes:
		var inner := box.position + box.size * Vector3(float(plane.normal.x < 0), float(plane.normal.y < 0), float(plane.normal.z < 0))
		if plane.is_point_over(inner):
			return false
	return true


static func _read(mesh: Mesh) -> Array:
	if mesh not in _known:
		_known[mesh] = []
		for i in mesh.get_surface_count():
			var data := RenderingServer.mesh_get_surface(mesh.get_rid(), i)
			var bytes := 2 if data.vertex_count <= 65535 else 4
			var levels := []
			for level: Dictionary in data.get("lods", []):
				levels.append([level.edge_length, level.index_data.size() / bytes / 3])
			_known[mesh].append([(data.index_count if data.get("index_count", 0) else data.vertex_count) / 3, levels])
	return _known[mesh]
