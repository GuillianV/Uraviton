# The test card of the testeur (a white square turned a little, on black) in a page, smoothed in several ways. Put in a copy by lissage_page.py.
extends Node3D

const WAYS := {"sans": [0, false], "2x": [1, false], "4x": [2, false], "fxaa": [0, true]}  # msaa_3d, fxaa.gd

var _fxaa: CanvasLayer = load("res://fxaa.gd").new()


func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color.BLACK
	add_child(world)
	var camera := Camera3D.new()
	add_child(camera)
	var matter := StandardMaterial3D.new()
	matter.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var square := MeshInstance3D.new()
	square.mesh = QuadMesh.new()
	square.material_override = matter
	square.rotation.z = 0.13
	square.position.z = -2.0
	add_child(square)
	add_child(_fxaa)
	for way: String in WAYS:
		get_window().msaa_3d = WAYS[way][0]
		_fxaa.visible = WAYS[way][1]
		for i in 10:
			await get_tree().process_frame
		JavaScriptBridge.eval("window.calls = []", true)
		for i in 3:
			RenderingServer.force_draw(false)
		JavaScriptBridge.eval("window.done = '%s'; window.told = window.calls.slice()" % way, true)
		while JavaScriptBridge.eval("window.done", true):
			await get_tree().process_frame
