# The seven screens one after the other, one second each.
extends Node

const HOME := preload("res://accueil/accueil.tscn")
const GAME := preload("res://principal.tscn")
var _home: Node


func _ready() -> void:
	GameScreen.density = 2.0
	_open(0)
	await _wait(1.0)
	_home.free()
	_open(1)
	await _wait(1.0)
	_home._go_to("ilot")
	await _wait(1.0)
	_home._go_back()
	_home._go_to("atelier")
	await _wait(1.0)
	_home._go_back()
	_home._go_to("arbre")
	await _wait(1.0)
	_home.free()
	var screen := preload("res://interface/chargement.tscn").instantiate()
	add_child(screen)
	screen.open("Le jardin", "jaune")
	await _wait(1.0)
	screen.free()
	for record_s in [0.0, 47.3, 41.0, 48.6]:
		var game := GAME.instantiate()
		game.level_path = GameLoader.FIRST_LEVEL
		add_child(game)
		var mast: Vector3 = game.level.finish.place
		game._back_place = mast + Vector3(0.0, 0.0, 3.0).rotated(Vector3.UP, game.level.finish.heading)
		game._back_heading = game.level.finish.heading
		game._go_back()
		await _wait(0.3)
		game.get_node("EcranJeu").hide()
		game._ball.ignore_finger()
		game._is_finished = true
		game.get_node("Resultat").show_result(47.3 if record_s != 48.6 else 47.94, record_s)
		await _wait(0.9)
		game.free()


func _open(stage: int) -> void:
	var path := "user://prises_%d.json" % OS.get_process_id()
	DirAccess.remove_absolute(path)
	var memory := GameMemory.new(path)
	if stage:
		for feat in ["arrivee", "minute"]:
			memory.add_feat(feat)
		memory.add_time(1, 47.3)
		memory.add_time(1, 52.18)
	_home = HOME.instantiate()
	_home.memory = memory
	add_child(_home)
	DirAccess.remove_absolute(path)


func _wait(duration_s: float) -> void:
	await get_tree().create_timer(duration_s).timeout
