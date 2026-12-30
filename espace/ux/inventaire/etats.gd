# The states of the buttons that the photographs of the game do not show, drawn by the code of the game (jeu/interface/bouton.gd).
extends Control

const D := TouchButton.Drawing
const ROUND := Vector2(52, 52)
## Place, size, scale, then what the button is given.
const BUTTONS: Array[Array] = [
	[Vector2(8, 8), ROUND, 1.0, {"drawing": D.GEAR}],
	[Vector2(68, 8), ROUND, 1.0, {"drawing": D.GEAR, "is_dark": true}],
	[Vector2(128, 8), ROUND, 1.0, {"drawing": D.GEAR, "is_held": true}],
	[Vector2(8, 72), ROUND, 1.0, {"drawing": D.SOUND}],
	[Vector2(68, 72), ROUND, 1.0, {"drawing": D.SOUND, "is_off": true}],
	[Vector2(128, 72), ROUND, 1.0, {"drawing": D.RESTART}],
	[Vector2(188, 72), ROUND, 1.0, {"drawing": D.SETTINGS}],
	[Vector2(8, 136), Vector2(160, 52), 1.0, {"drawing": D.SOUND, "text": "Son"}],
	[Vector2(180, 136), Vector2(160, 52), 1.0, {"drawing": D.SOUND, "text": "Son coupé", "is_off": true}],
	[Vector2(8, 200), Vector2(266, 64), 1.0, {"text": "Choisir cet Uravi", "text_size": 22, "is_dark": true}],
	[Vector2(8, 276), Vector2(266, 64), 1.0, {"text": "Choisir cet Uravi", "text_size": 22, "is_dark": true, "is_held": true}],
	[Vector2(284, 200), Vector2(90, 87), 1.0, {"drawing": D.ISLAND, "caption": "Retour"}],
	[Vector2(284, 296), Vector2(90, 87), 1.0, {"drawing": D.ISLAND, "caption": "Retour", "is_held": true}],
]


func _ready() -> void:
	for told in BUTTONS:
		var button := TouchButton.new()
		button.position = told[0]
		button.size = told[1]
		button.scale = Vector2.ONE * told[2]
		for key in told[3]:
			button.set(key, told[3][key])
		add_child(button)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size * 2.0), Color("e4e6e8"))
