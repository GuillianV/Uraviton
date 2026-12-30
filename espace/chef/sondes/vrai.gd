extends SceneTree
# True triangles: level of detail chosen as Godot 4.8 does (distance to the box of the group), times the copies.
var info = {}
func _init(): _go.call_deferred()
func detail(mesh):
	if not info.has(mesh):
		var s = []
		for i in mesh.get_surface_count():
			var d = RenderingServer.mesh_get_surface(mesh.get_rid(), i)
			var full = int(d.get("index_count", 0)) if d.get("index_count", 0) else int(d.vertex_count)
			var lods = []
			for k in d.get("lods", []): lods.append([k.edge_length, k.index_data.size() / (2 if d.vertex_count <= 65535 else 4) / 3])
			s.append([full / 3, lods])
		info[mesh] = s
	return info[mesh]
func pick(s, bias, dist, mult, thr):
	var r = s[0]
	for l in s[1]:
		if dist <= 0.0 or l[0] * bias / (dist * mult) > thr: break
		r = l[1]
	return r
func seen(box, planes):
	for p in planes:
		var c = box.position + Vector3(box.size.x if p.normal.x < 0 else 0.0, box.size.y if p.normal.y < 0 else 0.0, box.size.z if p.normal.z < 0 else 0.0)
		if p.is_point_over(c): return false
	return true
func _go():
	root.size = Vector2i(400, 400)
	var isle = load("res://art/ile_vivante.tscn").instantiate(); root.add_child(isle); await process_frame
	var path = load("res://art/ile_vivante/chemin.res")
	var things = []  # [mesh, transforms, bias, end, begin, name]
	var fixed = []
	for q in isle.find_children("*", "GeometryInstance3D", true, false):
		if q is MultiMeshInstance3D:
			var box = q.global_transform * q.get_aabb()
			var name = q.name.rstrip("0123456789")
			if name.begins_with("Herbe") or name.begins_with("Papillons"):
				fixed.append([q.multimesh.mesh, q.multimesh.visible_instance_count if q.multimesh.visible_instance_count >= 0 else q.multimesh.instance_count, 1.0, q.visibility_range_begin, q.visibility_range_end, box, "herbe"])
			else:
				var t = []
				for i in q.multimesh.instance_count: t.append(q.global_transform * q.multimesh.get_instance_transform(i))
				things.append([q.multimesh.mesh, t, q.lod_bias, q.visibility_range_end, name, box])
		elif q.mesh:
			fixed.append([q.mesh, 1, q.lod_bias, q.visibility_range_begin, q.visibility_range_end, q.global_transform * q.get_aabb(), "sol"])
	fixed.append([path, 1, 1.0, 0.0, 0.0, path.get_aabb(), "chemin"])
	var plans = {}
	for cell in [0, 48, 24, 16, 0.01]:
		var list = []
		for th in things:
			if cell == 0: list.append([th[0], th[1].size(), th[2], 0.0, th[3], th[5], th[4]]); continue
			var g = {}
			for t in th[1]:
				var k = Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell))
				if not g.has(k): g[k] = [0, null]
				var b = t * th[0].get_aabb()
				g[k][0] += 1; g[k][1] = b if g[k][1] == null else g[k][1].merge(b)
			for k in g: list.append([th[0], g[k][0], th[2], 0.0, th[3], g[k][1], th[4]])
		plans[cell] = list
	var cam = Camera3D.new(); cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; root.add_child(cam); cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.far = 4000
	var poses = JSON.parse_string(FileAccess.get_file_as_string("/tmp/poses.json"))
	for screen in [["Z Fold", 2451, 1357, 665.0 * 2451 / 1357], ["habituel", 1080, 1842, 390.0]]:
		root.size = Vector2i(screen[1], screen[2])
		var hw = tan(deg_to_rad(35.0)) * 390.0 / 844.0 * screen[3] / 390.0
		cam.fov = rad_to_deg(2.0 * atan(hw)); cam.current = true
		for w in 30: await process_frame
		print('RES vue ', root.get_visible_rect().size, root.size)
		for cell in plans:
			var sum = {"objets": 0, "herbe": 0, "sol": 0, "chemin": 0}; var most = 0; var calls = 0; var one = 0; var kinds = {}
			for p in poses:
				cam.global_transform = Transform3D(Basis(Quaternion(p[7],p[8],p[9],p[10]).normalized()), Vector3(p[4],p[5],p[6]))
				var planes = cam.get_frustum(); var here = 0
				for part in [fixed, plans[cell]]:
					for x in part:
						if not seen(x[5], planes): continue
						var mid = cam.position.distance_to(x[5].get_center())
						if x[4] > 0 and mid > x[4] or x[3] > 0 and mid < x[3]: continue
						var b = x[5]; var c = cam.position
						var dist = Vector3.ZERO.max(b.position - c).max(c - b.position - b.size).length()
						for s in detail(x[0]):
							var single = pick(s, x[2], dist, 2.0 * hw, 1.0 / screen[1]); var n = single * x[1]
							if x[0] != path: one += single if s[1].size() else n
							var kind = x[6] if part == fixed else "objets"
							sum[kind] += n; here += n; calls += 1
							if kind == "objets": kinds[x[6]] = kinds.get(x[6], 0) + n
				most = maxi(most, here)
			var line = ""
			for k in sum: line += " %s=%d" % [k, sum[k] / poses.size()]
			print("RES ", screen[0], " case=", cell, " total moy=", (sum.objets + sum.herbe + sum.sol + sum.chemin) / poses.size(), " max=", most, " appels=", calls / poses.size(), " compteur_moteur_attendu=", one / poses.size(), " |", line)
			if cell in [0, 16]:
				var ks = kinds.keys(); ks.sort_custom(func(a, b): return kinds[a] > kinds[b])
				var t = ""
				for k in ks.slice(0, 9): t += " %s=%d" % [k, kinds[k] / poses.size()]
				print("RES    ", t)
	quit()
