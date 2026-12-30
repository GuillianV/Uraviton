# The home island as the player sees it, with feats and balls won. The camera and the sheet are those of res://accueil/photo.tscn.
# Pictures: TAILLES=390x844 python espace/artiste/regarder.py DOSSIER res://vitrines/accueil.tscn 0.3 etape=1 vue=arbre hauts=6 boules=6
# Arguments: those of photo.gd, then hauts=0..6 (feats), boules=0..6 (balls on the shelf), montree=ID (ball on the stand).
# compte=/tmp/a.txt: adds a line there, what is drawn in this view.
extends Node3D

const Wide := preload("res://vitrines/ile.gd")
const SHELF: Array[String] = ["jaune", "bleue", "galet", "pasteque", "ballon", "agate"]


func _ready() -> void:
	var options := {"etape": "1", "vue": "ile", "hauts": "0", "boules": "0", "montree": "", "compte": ""}
	for argument in OS.get_cmdline_user_args():
		options[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	var photo: Node3D = load("res://accueil/photo.tscn").instantiate()
	add_child(photo)
	if get_viewport().get_visible_rect().size.aspect() > Wide.WIDE_FROM.aspect():
		_widen(photo, options.vue)
	var home: Node3D = photo.get_children().filter(func(child: Node) -> bool: return child.has_method("show_feats"))[0]
	home.show_feats(int(options.hauts))
	home.show_balls(SHELF.slice(0, int(options.boules)), options.montree)
	if options.compte:
		for i in 10:
			await RenderingServer.frame_post_draw
		var file := FileAccess.open(options.compte, FileAccess.READ_WRITE if FileAccess.file_exists(options.compte) else FileAccess.WRITE)
		file.seek_end()
		file.store_line("etape %s, %s, %s : %d triangles, %d appels de dessin" % [options.etape, options.vue, get_viewport().get_visible_rect().size,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


## On a wide screen: the view of a phone of 665, wider on the sides.
func _widen(photo: Node3D, view: String) -> void:
	var camera: HomeCamera = photo.get_node("Camera")
	var island: Node3D = photo.get_children().filter(func(child: Node) -> bool: return child.has_method("set_stage"))[0]
	var height_px := Wide.WIDE_FROM.y
	match view:
		"ile": camera.use(camera.get_island_view(height_px))
		"roule": camera.use(camera.get_roll_view(HomePlaces.find_in(island), "ilot", height_px))
		_: camera.use(camera.get_place_view(HomePlaces.find_in(island), view, height_px, photo.SHEET_PX[view]))
	Wide.widen(camera)
