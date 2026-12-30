# The home island with one model where the tree was, for the pictures of M113 only: nothing of it is in the game.
extends "res://art/accueil/ile_accueil.gd"

const MIDDLE := Vector3(3.0, HomePlaces.GROUND_M, -2.9)
const ROOM_M := 1.95
const TURNED_DEG := -9.0
const BEHIND_M := 2.0  # what stands behind would be read as a part of it

var model := "un"
var size := 1.0


func _add_objects(stage: int, islet: Vector3) -> void:
	var tool := SurfaceTool.new()
	var at := HomePlaces.STAGES[stage]
	for row in DECOR[stage]:
		var aside := Vector2(row[1] - MIDDLE.x, row[2] - MIDDLE.z)
		if aside.length() < ROOM_M or (aside.y < 0.0 and absf(aside.x) < BEHIND_M):
			continue
		var share: Vector2 = (Vector2(row[1], row[2]) - at.middle) / at.half
		_append(tool, row[0], _stand(Vector3(row[1], BEACH_M if share.length() > 1.06 else HomePlaces.GROUND_M, row[2]), row[3], row[4]))
	for row in ISLET_DECOR:
		_append(tool, row[0], _stand(islet + Vector3(row[1], 0.0, row[2]), row[3], row[4]))
	_append(tool, "accueil/atelier", $Reperes/Atelier.transform)
	_append(tool, "../vitrines/m113/" + model, _stand(MIDDLE, size, TURNED_DEG))
	tool.set_material(PAINT)
	_add_shape(tool.commit())
