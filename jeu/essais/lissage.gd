# Draws the same moments of a recorded play with several ways to smooth the edges. Started by jeu/essais/lissage.py, which writes the plan and puts the pictures together.
# xvfb-run godot --path jeu --rendering-method gl_compatibility --resolution 1080x1842 --fixed-fps 60 res://essais/lissage.tscn -- plan=/tmp/plan.json part=1/5
# One picture of the plan is drawn once per setting and per point: nothing moves between two of them, the wind included.
# A point is a place inside the pixel, from its centre. Several pictures without smoothing, each seen from one point, make by their mean what a card does with as many samples.
extends Node3D

const NEAR_SIDE := 0.13  # turn of the white square of the test card, in radians: its edges cross the pixels everywhere

var _plan: Dictionary
var _part := 0
var _parts := 1
var _game: Node3D
var _ball: RigidBody3D
var _camera := Camera3D.new()
var _drawn_s := 0.0
var _fxaa: CanvasLayer = load("res://essais/fxaa.gd").new()  # copied beside this file by lissage.py


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("plan="):
			_plan = JSON.parse_string(FileAccess.get_file_as_string(argument.trim_prefix("plan=")))
		elif argument.begins_with("part="):
			var words := argument.trim_prefix("part=").split("/")
			_part = int(words[0]) - 1
			_parts = int(words[1])
	RenderingServer.render_loop_enabled = false
	GameScreen.density = _plan.densite
	GameScreen.set("smoothing", 0)  # NONE: the game lays its own FXAA over every setting. « set »: the version 12 does not have it
	Journal.set_process(false)
	add_child(_camera)
	add_child(_fxaa)
	if _plan.mire:
		_open_card()
	else:
		_open_game()
	_camera.make_current()
	for i in 5:
		await get_tree().process_frame
	print("CARTE ", RenderingServer.get_video_adapter_name(), " ", RenderingServer.get_video_adapter_api_version(), " fenetre ", get_window().size)
	for i in _plan.images.size():
		await get_tree().process_frame
		if i % _parts == _part:
			await _draw_all(_plan.images[i])
	print("FINI")
	get_tree().quit(0)


func _open_game() -> void:
	_game = load("res://principal.tscn").instantiate()
	_game.level_path = "res://niveaux/tutoriel.json"
	add_child(_game)
	_ball = _game.get_node("Bille")
	_ball.freeze = true
	for node: Node in [_game, _ball, _game.get_node("Camera")]:
		node.set_process(false)
		node.set_physics_process(false)
	for node: Node3D in [_ball, _camera]:
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_camera.far = _game.get_node("Camera").far
	_camera.near = _game.get_node("Camera").near
	_camera.keep_aspect = Camera3D.KEEP_WIDTH


## A white square, turned a little, on black: the number of greys on its edges tells how many samples were really taken.
func _open_card() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	add_child(world)
	var matter := StandardMaterial3D.new()
	matter.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var square := MeshInstance3D.new()
	square.mesh = QuadMesh.new()
	square.material_override = matter
	square.rotation.z = NEAR_SIDE
	square.position.z = -2.0
	add_child(square)


func _draw_all(picture: Dictionary) -> void:
	if _game:
		_place(picture.pose, picture.roule)
		_game.get_node("EcranJeu").show_time(picture.chrono)
		await get_tree().process_frame  # the time is written on the next picture
	for name: String in picture.reglages:
		var setting: Dictionary = _plan.reglages[name]
		for property: String in setting.fenetre:
			get_window().set(property, setting.fenetre[property])
		RenderingServer.canvas_item_set_visible(_fxaa.get_child(0).get_canvas_item(), "fxaa" in setting)  # at once. « visible » empties the sheet and fills it again only on the next frame
		for i in setting.points.size():
			_look_from(Vector2(setting.points[i][0], setting.points[i][1]))
			RenderingServer.force_draw(false, picture.t - _drawn_s)
			_drawn_s = picture.t
			var image := get_window().get_texture().get_image()
			if picture.morceau:
				image = image.get_region(Rect2i(picture.morceau[0], picture.morceau[1], picture.morceau[2], picture.morceau[3]))
			image.convert(Image.FORMAT_RGB8)
			var file := FileAccess.open("%s/%s.%s.%d.ppm" % [_plan.sortie, picture.nom, name, i], FileAccess.WRITE)  # a PNG takes twice as long as the drawing
			file.store_buffer(("P6\n%d %d\n255\n" % [image.get_width(), image.get_height()]).to_ascii_buffer())
			file.store_buffer(image.get_data())
			file.close()


## The pose of jeu/journal/journal.gd: ball x y z, camera x y z, camera quaternion.
func _place(pose: Array, roll: Array) -> void:
	_ball.global_transform = Transform3D(Basis(Quaternion(roll[0], roll[1], roll[2], roll[3]).normalized()), Vector3(pose[0], pose[1], pose[2]))
	_camera.global_transform = Transform3D(Basis(Quaternion(pose[6], pose[7], pose[8], pose[9]).normalized()), Vector3(pose[3], pose[4], pose[5]))
	for node: Node3D in [_ball, _camera]:
		node.force_update_transform()


## The view of the game, moved by a part of a pixel: right and down.
func _look_from(point: Vector2) -> void:
	var fov: float = _game.get_node("Camera").fov if _game else 60.0
	if not point:
		_camera.set_perspective(fov, _camera.near, _camera.far)
		return
	var width := 2.0 * _camera.near * tan(deg_to_rad(fov) / 2.0)
	if not _game:
		width *= get_window().size.aspect()  # the card keeps its height
	var pixel := width / get_window().size.x
	_camera.set_frustum(2.0 * _camera.near * tan(deg_to_rad(fov) / 2.0), Vector2(point.x, -point.y) * pixel, _camera.near, _camera.far)
