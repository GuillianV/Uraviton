# M060, trial: writes the first turn for Blender, exactly as Godot has it (same order of the points: the light comes back by number).
# Argument after "--": a folder; then, for the whole island (vivant.py), the zone as x,z,width,length. Writes scene.json and one .bin for each mesh (points, normals, UV: float32; triangles: int32), y up as in Godot.
extends SceneTree

const LEVEL := "res://niveaux/tutoriel.json"
const FULLER := "res://vitrines/cuisson/decor.json"
const GROUND_COLOURS := {"herbe": [0.30, 0.55, 0.12], "bois": [0.52, 0.31, 0.16], "quartz": [0.85, 0.82, 0.74], "granit": [0.45, 0.5, 0.3], "plastique": [0.85, 0.65, 0.2], "ile": [0.08, 0.32, 0.10], "eau": [0.1, 0.4, 0.5]}

var _folder: String
var _zone := Rect2(-42.0, -104.0, 104.0, 142.0)  # x, z: what is baked; the phone draws shadows up to 40 m


func _init() -> void:
	_folder = OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().size() > 1:
		var numbers := OS.get_cmdline_user_args()[1].split_floats(",")
		_zone = Rect2(numbers[0], numbers[1], numbers[2], numbers[3])
	var ground: Array = []
	var level := Level.open(LEVEL)
	for picture: MeshInstance3D in level.find_children("*", "MeshInstance3D", true, false):
		var place := Transform3D.IDENTITY
		var node: Node3D = picture
		while node and node != level:
			place = node.transform * place
			node = node.get_parent() as Node3D
		for surface in picture.mesh.get_surface_count():
			var matter: String = picture.mesh.surface_get_material(surface).resource_path.get_file().get_basename()
			if matter not in GROUND_COLOURS:
				continue
			var arrays := picture.mesh.surface_get_arrays(surface)
			var corners: PackedVector3Array = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array(range(corners.size()))
			var file := "sol_%d.bin" % ground.size()
			_write(file, [corners.to_byte_array(), order.to_byte_array()])
			ground.append({"file": file, "points": corners.size(), "triangles": order.size() / 3, "colour": GROUND_COLOURS[matter], "matter": matter})
	var models := {}
	var things: Array = []
	for thing: Array in JSON.parse_string(FileAccess.get_file_as_string(FULLER)).objets:
		if not _zone.has_point(Vector2(thing[1][0], thing[1][2])):
			continue
		if thing[0] not in models:
			var scene: Node3D = load("res://art/%s.glb" % thing[0]).instantiate()
			var arrays: Array = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
			scene.free()
			var file := "objet_%d.bin" % models.size()
			_write(file, [arrays[Mesh.ARRAY_VERTEX].to_byte_array(), arrays[Mesh.ARRAY_NORMAL].to_byte_array(), arrays[Mesh.ARRAY_TEX_UV].to_byte_array(), arrays[Mesh.ARRAY_INDEX].to_byte_array()])
			models[thing[0]] = {"file": file, "points": arrays[Mesh.ARRAY_VERTEX].size(), "triangles": arrays[Mesh.ARRAY_INDEX].size() / 3}
		things.append(thing)
	var sun: DirectionalLight3D = load("res://art/soleil.tscn").instantiate()
	var way := -sun.basis.z
	FileAccess.open(_folder.path_join("scene.json"), FileAccess.WRITE).store_string(JSON.stringify({
		"ground": ground, "models": models, "things": things, "sun": [way.x, way.y, way.z],
		"zone": [_zone.position.x, _zone.position.y, _zone.size.x, _zone.size.y]}))
	print("SORTI %d objets, %d modèles, %d morceaux de sol" % [things.size(), models.size(), ground.size()])
	sun.free()
	level.free()
	quit(0)


func _write(file: String, parts: Array) -> void:
	var target := FileAccess.open(_folder.path_join(file), FileAccess.WRITE)
	for part: PackedByteArray in parts:
		target.store_buffer(part)
