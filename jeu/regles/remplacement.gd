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


## The engine gives a finger to the last node of the tree first. Behind the scene, the journal would miss what the buttons take.
## Called by each scene that can fill the screen, when it is ready: the scene that has just been added is always the last one.
static func put_journal_last(scene: Node) -> void:
	scene.get_tree().root.move_child.call_deferred(Journal, -1)  # the root accepts no change while it adds a scene
