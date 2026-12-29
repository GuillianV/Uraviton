# Main scene of a copy of the game, for espace/developpeur/navigateur_accueil.py: the home island at the stage asked by the page (?1), which can read window.accueil.
extends Node

const TIMES: Array[float] = [52.4, 53.1, 55.7]

var _home: Home


func _ready() -> void:
	var memory := GameMemory.new()
	if JavaScriptBridge.eval("location.search") == "?1":
		for feat in ["arrivee", "minute", "mur"]:
			memory.add_feat(feat)
		for time_s in TIMES:
			memory.add_time(1, time_s)
		memory.choose_ball("jaune")
	_home = load("res://accueil/accueil.tscn").instantiate()
	_home.memory = memory
	add_child(_home)


func _process(_delta: float) -> void:
	var told := {"is_home": is_instance_valid(_home)}
	if told.is_home:
		var part := get_viewport().get_visible_rect().size
		var ball: Vector3 = _home.get_node("Boule").global_position
		told.merge({"place": _home.place, "is_still": _home.is_still(), "is_ready": _home._loader.is_ready, "has_sheet": _home._sheet != null, "ball": [ball.x, ball.z], "way_s": _home._way_s, "ball_id": _home.memory.ball_id})
		told.zones = {}
		for name in Home.PLACES:
			var at: Vector2 = _home.get_zone(name).get_center() / part
			told.zones[name] = [at.x, at.y]
		for button: Array in [["jouer", "AccueilBoutons/Jouer"], ["ilot_jouer", "FeuilleNiveau/Papier/Principal"], ["ilot_retour", "FeuilleNiveau/Papier/Retour"], ["atelier_retour", "FeuilleAtelier/Papier/Retour"], ["arbre_retour", "FeuilleArbre/Papier/Retour"]]:
			var at: Vector2 = _home.get_node(button[1]).get_global_rect().get_center() / part
			told.zones[button[0]] = [at.x, at.y]
	JavaScriptBridge.eval("window.accueil = %s" % JSON.stringify(told), true)
