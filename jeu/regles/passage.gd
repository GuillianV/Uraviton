# From one scene to the other behind the loading screen: it is there at the picture that follows the tap, and leaves as soon as the new scene is drawn without a stop.
# Before it leaves, the new scene gets everything ready that it will show later: its prepare(), if it has one. Nothing heavy is left for the game.
# The picture is interface/chargement.tscn. It takes the fingers until close(), then fades while the game already plays.
class_name LoadingPassage
extends Node

const SCREEN := preload("res://interface/chargement.tscn")
const NAME := "Chargement"  # under the root, so that it stays while the scenes change
const WORK_MS := 30.0  # between two pictures
const SMOOTH_MS := 50.0  # a picture that takes less is not a stop
const SMOOTH_COUNT := 2
const LONGEST_MS := 1000.0  # a slow phone never gets there: it plays all the same

var _speck := ImageTexture.create_from_image(Image.create_empty(1, 1, false, Image.FORMAT_RGBA8))


## loader: finishes its work first. make: gives the new scene.
static func cross(old: Node, title: String, ball_id: String, loader: GameLoader, make: Callable) -> void:
	var passage := LoadingPassage.new()
	passage.name = NAME
	old.get_tree().root.add_child(passage)
	SceneSwap.put_journal_last(passage)
	passage._cross(old, title, ball_id, loader, make)


## Over a scene that is already in the tree, until the game is ready behind it: the opening of the game.
static func cover(scene: Node, title: String, ball_id: String, loader: GameLoader) -> void:
	cross(scene, title, ball_id, loader, func() -> Node: return scene)


func _cross(old: Node, title: String, ball_id: String, loader: GameLoader, make: Callable) -> void:
	var tree := get_tree()
	var screen := SCREEN.instantiate()
	add_child(screen)
	screen.open(title, ball_id)
	await screen.shown
	while not loader.is_ready:
		var began_ms := _get_ms()
		while not loader.is_ready and _get_ms() - began_ms < WORK_MS:
			loader.do_step()
		await tree.process_frame
	var scene: Node = make.call()
	if scene != old:
		SceneSwap.replace(old, scene)
	tree.root.move_child(self, -1)  # after the new scene, or else it would hear the fingers first
	await tree.process_frame  # the first picture of the new scene, the longest
	if scene.has_method("prepare"):
		await scene.prepare()
	_wait_for_card()
	await _wait_smooth()
	screen.close()
	await screen.visibility_changed  # the end of the fade
	queue_free()


func _wait_smooth() -> void:
	var began_ms := _get_ms()
	var last_ms := began_ms
	var count := 0
	while count < SMOOTH_COUNT and last_ms - began_ms < LONGEST_MS:
		await get_tree().process_frame
		_wait_for_card()
		var now_ms := _get_ms()
		count = count + 1 if now_ms - last_ms < SMOOTH_MS else 0
		last_ms = now_ms


## Comes back once the card has drawn all it was given. Without this, the game is ahead of it and believes that the pictures are quick.
func _wait_for_card() -> void:
	_speck.get_image()  # one point, read back from the card


## Not delta: the engine shortens it when a picture is very long.
func _get_ms() -> float:
	return Time.get_ticks_usec() / 1000.0
