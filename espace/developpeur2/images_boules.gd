# Makes a picture of each ball from its real material, with the light and the side that the workshop had when it drew them in 3D (until v21). Played by images.sh.
extends Node

const TURN := Vector3(0.5, 0.6, 0.2)  # the side that shows their drawing best


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var view := _make_view(int(args[1]))
	var ball: MeshInstance3D = view.get_child(0)
	for id: String in Balls.NAMES:
		ball.material_override = Balls.get_look(id)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		for i in 3:
			await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png("%s/%s.png" % [args[0], id])
	get_tree().quit(0)


func _make_view(size_px: int) -> SubViewport:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.size = Vector2i.ONE * size_px
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.rotation = TURN
	ball.scale = Vector3.ONE * UraviPicture.BALL_SHARE
	view.add_child(ball)
	var air := Environment.new()
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.7, 0.82, 1.0)
	air.ambient_light_energy = 0.75
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment = air
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -22.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.84)
	sun.light_energy = 0.95
	view.add_child(sun)
	var camera := Camera3D.new()
	camera.position.z = 5.0
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.0
	view.add_child(camera)
	add_child(view)
	return view
