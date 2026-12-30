# What the player sees of a version, on moments of a recorded play: what appears at once, the shadow of the ball, the grass that moves. The smoothing is that of the game: nothing is told to the window.
# xvfb-run godot --path jeu --rendering-method gl_compatibility --resolution 1080x1842 --fixed-fps 60 res://essais/vues.tscn -- plan=/tmp/plan.json faire=apparitions|ombre|film [panne=coupe|sans_ombre]
# Started by jeu/essais/v13.py, which writes the plan: poses (one per sixtieth of a second), densite, sortie, and what each part needs.
#   apparitions: every square of the scenery that comes, goes or changes of look while in view, along the whole way; the largest ones are drawn just before and just after, from the same place.
#   ombre: the same view with the ball and without it, and where its shadow should fall.
#   film: the pictures between two moments.
#   panne=coupe: the scenery ends at 20 m. panne=sans_ombre: the game no longer tells the ground where the ball is. The check must ring.
extends "res://essais/lissage.gd"

const AWAY := Vector3(0.0, -500.0, 0.0)
const CUT_M := 20.0
const HIDDEN_PX := 2.0  # smaller things are not counted
const MARGIN_M := 1000.0

var _values := {"faire": "apparitions", "panne": ""}
var _shown_s := 0.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=")
		_values[parts[0]] = parts[1]
	_plan = JSON.parse_string(FileAccess.get_file_as_string(_values.plan))
	RenderingServer.render_loop_enabled = false
	GameScreen.density = _plan.densite
	Journal.set_process(false)
	add_child(_camera)
	_open_game()
	_camera.fov = _game.get_node("Camera").fov
	_camera.make_current()
	for i in 5:
		await get_tree().process_frame
	print("LISSAGE msaa ", get_viewport().msaa_3d, " choix ", GameScreen.get("smoothing"), " fenetre ", get_window().size)
	match _values.faire:
		"apparitions": await _look_for_changes()
		"ombre": await _look_at_shadow()
		"film": await _film()
	print("FINI")
	get_tree().quit(0)


func _shoot(name_of: String, at_s: float, piece := []) -> void:
	RenderingServer.force_draw(false, maxf(at_s - _shown_s, 0.0))
	_shown_s = maxf(at_s, _shown_s)
	var image := get_window().get_texture().get_image()
	if piece:
		image = image.get_region(Rect2i(piece[0], piece[1], piece[2], piece[3]))
	image.convert(Image.FORMAT_RGB8)
	var file := FileAccess.open("%s/%s.ppm" % [_plan.sortie, name_of], FileAccess.WRITE)
	file.store_buffer(("P6\n%d %d\n255\n" % [image.get_width(), image.get_height()]).to_ascii_buffer())
	file.store_buffer(image.get_data())


func _go(moment: Dictionary) -> void:
	_place(moment.pose, moment.roule)
	_game.get_node("EcranJeu").show_time(moment.chrono)
	for i in 2:
		await get_tree().process_frame  # the island tells the ground where the ball is


func _film() -> void:
	for i in _plan.film.size():
		await _go(_plan.film[i])
		_shoot("film%04d" % i, _plan.film[i].t, _plan.morceau)


# ---- What appears at once

func _look_for_changes() -> void:
	var ranged: Array[GeometryInstance3D] = []
	for node: GeometryInstance3D in _game.find_children("*", "GeometryInstance3D", true, false):
		if _values.panne == "coupe" and node.visibility_range_end > CUT_M and node.visibility_range_begin == 0.0:
			node.visibility_range_end = CUT_M
		if node.visibility_range_end > 0.0 or node.visibility_range_begin > 0.0:
			ranged.append(node)
	var middles: Array[Vector3] = []
	for node in ranged:
		middles.append(node.global_transform * node.get_aabb().get_center())
	var was: Array[bool] = []
	var steps := []
	var moments: Array = _plan.moments
	for k in moments.size():
		var pose: Array = moments[k].pose
		_place(pose, moments[k].roule)
		var changed := []
		var jumped: bool = k > 0 and _camera.global_position.distance_to(_get_eye(moments[k - 1])) > 2.0
		for i in ranged.size():
			var far := _camera.global_position.distance_to(middles[i])
			var node := ranged[i]
			var is_seen := far >= node.visibility_range_begin and (node.visibility_range_end == 0.0 or far < node.visibility_range_end)
			if k == 0:
				was.append(is_seen)
			elif was[i] != is_seen:
				was[i] = is_seen
				if not jumped:
					var size := _get_size(node)
					if size.x > HIDDEN_PX:
						changed.append({"i": i, "nom": _name_of(node), "vient": is_seen, "loin": snappedf(far, 0.1), "haut_px": snappedf(size.x, 0.1), "combien": int(size.y)})
		if changed:
			steps.append({"k": k, "t": moments[k].t, "quoi": changed})
	var worth := func(step: Dictionary) -> float: return step.quoi.reduce(func(sum: float, thing: Dictionary) -> float: return sum + thing.haut_px * thing.haut_px * thing.combien, 0.0)
	var order := steps.duplicate()
	order.sort_custom(func(a: Dictionary, z: Dictionary) -> bool: return worth.call(a) > worth.call(z))
	# The scenery that goes is not grass: both kinds must be among the pictures.
	var drawn := order.filter(func(step: Dictionary) -> bool: return step.quoi.any(func(thing: Dictionary) -> bool: return thing.nom != "Herbe")).slice(0, _plan.combien)
	var scenery := drawn.map(func(step: Dictionary) -> int: return step.k)
	drawn += order.filter(func(step: Dictionary) -> bool: return step not in drawn).slice(0, _plan.combien)
	drawn.sort_custom(func(a: Dictionary, z: Dictionary) -> bool: return a.k < z.k)
	for step: Dictionary in drawn:
		await _go(moments[step.k])
		_shoot("apres%04d" % step.k, step.t)
		var kept := []
		for thing: Dictionary in step.quoi:
			if step.k in scenery and thing.nom == "Herbe":
				continue  # the grass would hide what the scenery does
			var node := ranged[thing.i]
			kept.append([node, node.visible, node.visibility_range_begin, node.visibility_range_end])
			node.visible = not thing.vient
			node.visibility_range_begin = 0.0
			node.visibility_range_end = 0.0
		_shoot("avant%04d" % step.k, step.t)
		for row: Array in kept:
			row[0].visible = row[1]
			row[0].visibility_range_begin = row[2]
			row[0].visibility_range_end = row[3]
	# A square that the engine drops because its box is wrong would go at the side of the screen.
	var many := _game.find_children("*", "MultiMeshInstance3D", true, false)
	for node: GeometryInstance3D in many:
		node.lod_bias = MARGIN_M  # a wider box is also a nearer one: always the finest model, in both pictures
	for i in _plan.bords.size():
		await _go(_plan.bords[i])
		_shoot("bord%d" % i, _plan.bords[i].t)
		for node: GeometryInstance3D in many:
			node.extra_cull_margin = MARGIN_M
		_shoot("large%d" % i, _plan.bords[i].t)
		for node: GeometryInstance3D in many:
			node.extra_cull_margin = 0.0
	_write("apparitions", {"suivis": ranged.size(), "pas": steps, "decor": scenery, "dessines": drawn.map(func(step: Dictionary) -> int: return step.k)})


func _get_eye(moment: Dictionary) -> Vector3:
	return Vector3(moment.pose[3], moment.pose[4], moment.pose[5])


func _name_of(node: GeometryInstance3D) -> String:
	if node is MultiMeshInstance3D and node.multimesh.mesh.resource_path:
		return node.multimesh.mesh.resource_path.get_file().get_slice(".", 0)
	return String(node.name).rstrip("0123456789")


## The height in points of its tallest thing in view, and how many are in view.
func _get_size(node: GeometryInstance3D) -> Vector2:
	var tallest := 0.0
	var many := 0
	var point_at_1m := get_window().size.x / 2.0 / tan(deg_to_rad(_camera.fov) / 2.0)
	var is_many := node is MultiMeshInstance3D
	var box: AABB = node.multimesh.mesh.get_aabb() if is_many else node.get_aabb()
	for i in node.multimesh.instance_count if is_many else 1:
		var at: Transform3D = node.global_transform * (node.multimesh.get_instance_transform(i) if is_many else Transform3D.IDENTITY)
		var middle := at * box.get_center()
		if not _camera.is_position_in_frustum(middle):
			continue
		many += 1
		tallest = maxf(tallest, box.size.y * at.basis.y.length() / maxf(-(_camera.global_transform.affine_inverse() * middle).z, 0.1) * point_at_1m)
	return Vector2(tallest, many)


func _write(name_of: String, value: Variant) -> void:
	FileAccess.open("%s/%s.json" % [_plan.sortie, name_of], FileAccess.WRITE).store_string(JSON.stringify(value))


# ---- The shadow of the ball

## In points of the picture: the engine answers in the units of the interface.
func _get_spot(place: Vector3) -> Vector2:
	return _camera.unproject_position(place) * get_window().size.x / get_viewport().get_visible_rect().size.x


func _look_at_shadow() -> void:
	var sun: Vector3 = _game.get_node("Soleil").global_basis.z.normalized()  # toward it
	var found := []
	if _values.panne == "sans_ombre":
		_game.find_child("Soleil", true, false).shadow_enabled = false
		for node in _game.find_children("*", "Node3D", true, false):
			if node.get_script() and node.get_script().resource_path.ends_with("ile_vivante.gd"):
				node.set_process(false)
	for place: Dictionary in _plan.ombres:
		var moment: Dictionary = place.moment
		var finish: Vector3 = _game.level.finish.place
		if place.get("mat"):  # beside the mast, or between it and the sun
			var flat := Vector3(sun.x, 0.0, sun.z).normalized()
			var ball := finish + (flat * 2.0 if place.mat == "sur" else flat.rotated(Vector3.UP, PI / 2.0) * 1.3) + Vector3.UP * (0.5 if place.mat == "a_cote" else 1.0 + 2.0 * sun.y / Vector2(sun.x, sun.z).length())
			var eye := ball + flat.rotated(Vector3.UP, 1.2) * 6.0 + Vector3.UP * 4.0
			var turn := Basis.looking_at(finish.lerp(ball, 0.5) - eye).get_rotation_quaternion()
			moment = moment.duplicate()
			moment.pose = [ball.x, ball.y, ball.z, eye.x, eye.y, eye.z, turn.x, turn.y, turn.z, turn.w]
		moment.pose[1] += place.get("plus_haut", 0.0)
		await _go(moment)
		await get_tree().physics_frame
		var ball_at := _ball.global_position
		var ray := PhysicsRayQueryParameters3D.create(ball_at, ball_at - sun * 60.0)
		ray.exclude = [_ball.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		_shoot("ombre_%s_avec" % place.nom, moment.t)
		var eye_right := _camera.global_basis.x
		var spot := _get_spot(hit.position) if hit else Vector2(-1.0, -1.0)
		var disc := _get_spot(ball_at)
		var row := {"nom": place.nom, "sur": hit.collider.name if hit else "", "tombe_a": [spot.x, spot.y], "bille": [disc.x, disc.y], "rayon": disc.distance_to(_get_spot(ball_at + eye_right * 0.5))}
		if hit:
			row["large"] = spot.distance_to(_get_spot(hit.position + eye_right * 0.5))
		found.append(row)
		_ball.global_position = AWAY
		_ball.force_update_transform()
		for i in 2:
			await get_tree().process_frame
		_shoot("ombre_%s_sans" % place.nom, moment.t)
	_write("ombres", found)
