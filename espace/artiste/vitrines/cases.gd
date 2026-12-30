# Tries the things grouped by squares of the ground, in a scene to look at, without touching the game.

static func cut(game: Node, side: float) -> void:
	for look: MultiMeshInstance3D in game.find_children("*", "MultiMeshInstance3D", true, false):
		if look.name.begins_with("Herbe") or look.name.begins_with("Papillons") or look.name == &"Confettis":
			continue
		var squares := {}
		for i in look.multimesh.instance_count:
			var place := look.global_transform * look.multimesh.get_instance_transform(i)
			var key := Vector2i(floori(place.origin.x / side), floori(place.origin.z / side))
			squares.get_or_add(key, []).append(place)
		for places: Array in squares.values():
			var one := look.duplicate() as MultiMeshInstance3D
			var middle := Vector3.ZERO
			for place: Transform3D in places:
				middle += place.origin / places.size()
			one.multimesh = MultiMesh.new()
			one.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			one.multimesh.mesh = look.multimesh.mesh
			one.multimesh.instance_count = places.size()
			for i in places.size():
				one.multimesh.set_instance_transform(i, places[i].translated(-middle))
			look.add_sibling(one, true)
			one.global_transform = Transform3D(Basis.IDENTITY, middle)
		look.queue_free()
