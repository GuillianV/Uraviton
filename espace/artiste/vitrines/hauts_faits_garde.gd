# The home island with what keeps the feats won: photos on a line, or trophies on a stand, where the tree was. For the pictures of docs/artiste/hauts_faits only: nothing of it is in the game.
extends "res://art/accueil/ile_accueil.gd"

const Trophy := preload("res://vitrines/hauts_faits_trophee.gd")
const MIDDLE := Vector3(3.05, HomePlaces.GROUND_M, -2.9)
const HALF_M := 1.62
const PHOTO := Vector2(0.94, 1.08)  # the white card
const PICTURE_M := 0.8
const LINES_M: Array[float] = [2.95, 1.62]
const WOOD := Color("8a5a3a")
const TROPHIES: Array[String] = ["objets/sapin", "ile/ruine_colonne", "objets/rocher", "objets/cloture", "ile/souche_creuse"]

var kept := "photos"
var pictures: Array[Texture2D] = []
var ball_look := "or"


func _add_objects(stage: int, islet: Vector3) -> void:
	var tool := SurfaceTool.new()
	var at := HomePlaces.STAGES[stage]
	for row in DECOR[stage]:
		if Vector2(row[1] - MIDDLE.x, row[2] - MIDDLE.z).length() < 1.9 and row[0] != "accueil/fleurs_blanches":
			continue
		var share: Vector2 = (Vector2(row[1], row[2]) - at.middle) / at.half
		_append(tool, row[0], _stand(Vector3(row[1], BEACH_M if share.length() > 1.06 else HomePlaces.GROUND_M, row[2]), row[3], row[4]))
	for row in ISLET_DECOR:
		_append(tool, row[0], _stand(islet + Vector3(row[1], 0.0, row[2]), row[3], row[4]))
	_append(tool, "accueil/atelier", $Reperes/Atelier.transform)
	tool.set_material(PAINT)
	_add_shape(tool.commit())
	var place := Node3D.new()
	place.position = MIDDLE
	place.rotation.y = deg_to_rad(-6.0)
	_shapes.add_child(place)
	if kept == "photos":
		_hang_photos(place)
	else:
		_stand_trophies(place)


func _hang_photos(place: Node3D) -> void:
	var wood := Trophy.make_wood(WOOD)
	for side: float in [-1.0, 1.0]:
		var post := CylinderMesh.new()
		post.top_radius = 0.085
		post.bottom_radius = 0.11
		post.height = 3.2
		Trophy._add(place, post, wood, Transform3D(Basis.IDENTITY, Vector3(side * HALF_M, 1.6, 0.0)))
	var turns := [-3.0, 2.0, -1.5, 3.0, -2.5, 1.5]
	for line in 2:
		var last := _get_line(line, 0.0)
		for step in range(1, 17):
			var next := _get_line(line, step / 16.0)
			var piece := BoxMesh.new()
			piece.size = Vector3(last.distance_to(next) + 0.01, 0.035, 0.035)
			Trophy._add(place, piece, Trophy.make_wood(Color("fff6df")), Transform3D(Basis(Vector3.BACK, (next - last).angle_to(Vector3.RIGHT) * signf(next.y - last.y)), (last + next) / 2.0))
			last = next
		for i in 3:
			if line * 3 + i < pictures.size():
				_hang(place, pictures[line * 3 + i], _get_line(line, [0.185, 0.5, 0.815][i]), turns[line * 3 + i])


func _get_line(line: int, share: float) -> Vector3:
	return Vector3(lerpf(-HALF_M, HALF_M, share), LINES_M[line] - 0.14 * sin(PI * share), 0.0)


func _hang(place: Node3D, picture: Texture2D, at: Vector3, turned_deg: float) -> void:
	var photo := Node3D.new()
	photo.position = at + Vector3(0.0, 0.02, 0.05)
	photo.rotation = Vector3(deg_to_rad(-9.0), 0.0, deg_to_rad(turned_deg))
	place.add_child(photo)
	var card := BoxMesh.new()
	card.size = Vector3(PHOTO.x, PHOTO.y, 0.02)
	var paper := Trophy.make_wood(Color("ffffff"))
	paper.emission_enabled = true
	paper.emission = Color(0.12, 0.12, 0.12)
	Trophy._add(photo, card, paper, Transform3D(Basis.IDENTITY, Vector3(0.0, -PHOTO.y / 2.0, 0.0)))
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_texture = picture
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var view := QuadMesh.new()
	view.size = Vector2.ONE * PICTURE_M
	Trophy._add(photo, view, glass, Transform3D(Basis.IDENTITY, Vector3(0.0, -PICTURE_M / 2.0 - 0.07, 0.016)))
	var peg := BoxMesh.new()
	peg.size = Vector3(0.085, 0.2, 0.08)
	Trophy._add(photo, peg, Trophy.make_wood(Color("f2b71f")), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.02)))


## Two steps against a wall of boards, room for three on each.
func _stand_trophies(place: Node3D) -> void:
	var wood := Trophy.make_wood(WOOD)
	var dark := Trophy.make_wood(Color("6f452c"))
	for step: Array in [[Vector3(3.3, 0.45, 0.95), Vector3(0.0, 0.225, 0.55), wood], [Vector3(3.3, 1.25, 0.95), Vector3(0.0, 0.625, -0.4), wood]]:
		var box := BoxMesh.new()
		box.size = step[0]
		Trophy._add(place, box, step[2], Transform3D(Basis.IDENTITY, step[1]))
	for i in 5:
		var board := BoxMesh.new()
		board.size = Vector3(0.68, 2.55, 0.1)
		Trophy._add(place, board, dark if i % 2 else wood, Transform3D(Basis.IDENTITY, Vector3((i - 2) * 0.68, 1.275, -0.92)))
	for i in TROPHIES.size():
		var trophy := Trophy.make(TROPHIES[i], ball_look)
		trophy.position = Vector3((i % 3 - 1) * 1.05, 1.25 if i < 3 else 0.45, -0.38 if i < 3 else 0.55)
		trophy.scale = Vector3.ONE * 1.12
		trophy.rotation.y = 0.4 if "cloture" not in TROPHIES[i] else 0.15
		place.add_child(trophy)
