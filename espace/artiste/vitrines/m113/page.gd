# The right page of the book of M132: the icons of the list, printed on the paper. They come from m114/icones.gd, never redrawn here.
class_name BookPage
extends MeshInstance3D

## The page of make_book in m113_objets.py, in metres: its height above the board, from the spine to the edge.
const CURVE: Array[Vector2] = [Vector2(0.0, 0.1), Vector2(0.12, 0.27), Vector2(0.32, 0.38), Vector2(0.55, 0.39), Vector2(0.85, 0.33), Vector2(1.2, 0.26), Vector2(1.5, 0.22)]
const ABOVE_M := 0.012
const LEAN := 0.4  # the print slides towards the reader where the paper rises, so that a round stays round for our two cameras
const FLAT_M := 0.32
const PAPER := Color("ffffff")  # what the page shows in the sun
const PIXELS_PER_M := 512.0
const PAGE := Rect2(0.04, -1.07, 1.44, 2.14)
## Across from the spine, along towards the reader, radius of the medal: by number of feats.
const PLACES := {
	1: [Vector3(0.71, -0.07, 0.57)],
	2: [Vector3(0.6, -0.55, 0.45), Vector3(0.6, 0.48, 0.45)],
	3: [Vector3(0.69, -0.45, 0.55), Vector3(0.43, 0.66, 0.3), Vector3(1.07, 0.66, 0.3)],  # the last one large, the two before it below
}


## kinds: the drawings, the last won first. book: where the model stands.
func show_feats(kinds: PackedStringArray, book: Transform3D) -> void:
	transform = book * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(36.0)), Vector3(0.0, 1.62, 0.0))  # stand() in m113_objets.py
	mesh = _make_sheet()
	var view := SubViewport.new()
	view.size = Vector2i(PAGE.size * PIXELS_PER_M)
	view.transparent_bg = true
	view.msaa_2d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var paper := TouchZone.new()
	paper.size = view.size
	view.add_child(paper)
	paper.draw.connect(func() -> void:
		for i in kinds.size():
			var place: Vector3 = PLACES[kinds.size()][i]
			FeatIcons.draw_medal(paper, kinds[i], (Vector2(place.x, place.y) - PAGE.position) * PIXELS_PER_M, place.z * PIXELS_PER_M, TouchZone.YELLOW, PAPER))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var picture := view.get_texture().get_image()
	view.queue_free()
	picture.generate_mipmaps()  # far away, the thin strokes would flicker
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # the colours of the list, exactly
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_PREMULT_ALPHA
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	look.albedo_texture = ImageTexture.create_from_image(picture)
	material_override = look


func _make_sheet() -> ArrayMesh:
	var across := [PAGE.position.x]
	for point in CURVE:
		if point.x > PAGE.position.x and point.x < PAGE.end.x:
			across.append(point.x)
	across.append(PAGE.end.x)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in across.size() - 1:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var x: float = across[i + corner.x]
			tool.set_uv(Vector2((x - PAGE.position.x) / PAGE.size.x, corner.y))
			var height := _get_height(x)
			tool.add_vertex(Vector3(x, height + ABOVE_M, PAGE.position.y + PAGE.size.y * corner.y + (height - FLAT_M) * LEAN))
	return tool.commit()


func _get_height(across: float) -> float:
	for i in CURVE.size() - 1:
		if across <= CURVE[i + 1].x:
			return remap(across, CURVE[i].x, CURVE[i + 1].x, CURVE[i].y, CURVE[i + 1].y)
	return CURVE[-1].y
