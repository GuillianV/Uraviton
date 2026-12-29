# From one scene to the other behind the loading screen: it is there at the picture that follows the tap, and leaves as soon as the new scene is drawn without a stop.
# The picture is interface/chargement.tscn: open(title), then close(), after which it frees itself.
class_name LoadingPassage
extends Node

const SCREEN := preload("res://interface/chargement.tscn")
const NAME := "Chargement"  # under the root, so that it stays while the scenes change
const WORK_MS := 30.0  # between two pictures
const SMOOTH_MS := 50.0  # a picture that takes less is not a stop
const SMOOTH_COUNT := 2
const LONGEST_MS := 1000.0  # a slow phone never gets there: it plays all the same


## loader: finishes its work first. make: gives the new scene.
static func cross(old: Node, title: String, loader: GameLoader, make: Callable) -> void:
	var passage := LoadingPassage.new()
	passage.name = NAME
	old.get_tree().root.add_child(passage)
	passage._cross(old, title, loader, make)


func _cross(old: Node, title: String, loader: GameLoader, make: Callable) -> void:
	var tree := get_tree()
	var screen := SCREEN.instantiate()
	add_child(screen)
	screen.open(title)
	tree.root.gui_disable_input = true  # neither the game nor the journal hears a finger that nothing answers
	await tree.process_frame
	await tree.process_frame  # the screen is drawn
	while not loader.is_ready:
		var began_ms := _get_ms()
		while not loader.is_ready and _get_ms() - began_ms < WORK_MS:
			loader.do_step()
		await tree.process_frame
	SceneSwap.replace(old, make.call())
	await tree.process_frame  # the first picture of the new scene, the longest
	await _wait_smooth()
	tree.root.gui_disable_input = false
	screen.tree_exited.connect(queue_free)
	screen.close()


func _wait_smooth() -> void:
	var began_ms := _get_ms()
	var last_ms := began_ms
	var count := 0
	while count < SMOOTH_COUNT and last_ms - began_ms < LONGEST_MS:
		await get_tree().process_frame
		var now_ms := _get_ms()
		count = count + 1 if now_ms - last_ms < SMOOTH_MS else 0
		last_ms = now_ms


## Not delta: the engine shortens it when a picture is very long.
func _get_ms() -> float:
	return Time.get_ticks_usec() / 1000.0
