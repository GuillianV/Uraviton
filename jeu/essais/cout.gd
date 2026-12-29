# What the real game costs to draw while the robot plays: the most triangles and draw calls in one image, and where. Shadows are counted.
# One image in `une_sur` is drawn, without waiting for a screen: the machine has no graphics card, so nothing here says how fast it is.
# xvfb-run -a godot --path jeu --rendering-method gl_compatibility --resolution 390x665 --fixed-fps 15 res://essais/cout.tscn -- niveau=res://niveaux/tutoriel.json [passe=...] joueur=rapide graine=1 sortie=/tmp/c.jsonl [une_sur=3]
extends "res://essais/film.gd"

var _one_in := 3
var _frame := 0
var _drawn_count := 0
var _peak := {"triangles": 0, "appels": 0}
var _where := {}


func _ready() -> void:
	super()
	_one_in = int(_changes.get("une_sur", 3))
	_changes.erase("une_sur")


func _process(_delta: float) -> void:
	_frame += 1
	if not _game or _frame % _one_in:
		return
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	_drawn_count += 1
	var seen := {
		"triangles": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"appels": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
	}
	for name: String in seen:
		if seen[name] > _peak[name]:
			_peak[name] = seen[name]
			_where[name] = str(_ball.global_position.snappedf(0.1)) + (" après le mât" if _after else "")


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		print("COUT ", JSON.stringify({"images": _drawn_count, "plus": _peak, "ou": _where}))
