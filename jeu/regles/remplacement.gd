# One scene takes the place of another in the tree: the home island and the game.
class_name SceneSwap


static func replace(old: Node, new: Node) -> void:
	var tree := old.get_tree()
	var parent := old.get_parent()
	var is_main := tree.current_scene == old
	parent.remove_child(old)
	parent.add_child(new)
	if is_main:
		tree.current_scene = new
	old.queue_free()
