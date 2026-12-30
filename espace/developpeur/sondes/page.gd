# Added as an autoload to a copy of the game by navigateur_accueil.py and navigateur_partie.py: the page can read window.accueil, the scene that is shown and where to touch it.
# window.images: one line for each picture. window.au_mat: the ball is put on the mast.
# window.lissage: NONE, FXAA or MSAA_4X, whatever the pace. window.fige: the time of the game stops. For nettete.py. window.lent: under 17 pictures per second, on any machine.
# window.visite: share of the way to the mast where the ball is put; window.choc: one hit; both for depart.py.
# window.temps_fini: a time kept as at the end of a game. For navigateur_onglets.py.
# ?1 : the memory already has balls and times when the game opens. Otherwise the game is exactly as published.
extends Node

const TIMES: Array[float] = [52.4, 53.1, 55.7]
const HOME_BUTTONS := {
	"jouer": "AccueilBoutons/Jouer", "roue": "AccueilBoutons/Roue", "son": "AccueilBoutons/Son",
	"ilot_jouer": "FeuilleNiveau/Papier/Principal",
	"atelier_choisir": "FeuilleAtelier/Papier/Principal", "atelier_retour": "FeuilleAtelier/Papier/Retour", "arbre_retour": "FeuilleArbre/Papier/Retour",
}
const GAME_BUTTONS := {"son": "EcranJeu/Son", "recommencer": "EcranJeu/Recommencer", "fin_recommencer": "Resultat/Papier/Principal", "fin_retour": "Resultat/Papier/Retour"}


func _enter_tree() -> void:
	RenderingServer.frame_post_draw.connect(_note_picture)
	if JavaScriptBridge.eval("location.search") != "?1":
		return
	var memory := GameMemory.new()
	for feat in ["arrivee", "minute", "mur"]:
		memory.add_feat(feat)
	for time_s in TIMES:
		memory.add_time(1, time_s)
	memory.choose_ball("jaune")


func _process(_delta: float) -> void:
	get_viewport().disable_3d = JavaScriptBridge.eval("!!window.sans_3d")  # without a graphics card, most of the time goes there
	var smoothing: Variant = JavaScriptBridge.eval("window.lissage || ''")
	if smoothing:
		GameScreen.is_pace_watched = false
		if GameScreen.smoothing != GameScreen.Smoothing[smoothing]:
			GameScreen.smoothing = GameScreen.Smoothing[smoothing]
	if JavaScriptBridge.eval("!!window.lent"):
		OS.delay_msec(60)
	Engine.time_scale = 0.0 if JavaScriptBridge.eval("!!window.fige") else 1.0
	var scene := get_tree().current_scene
	if not scene:
		return
	var finished: Variant = JavaScriptBridge.eval("var asked = window.temps_fini ?? -1; window.temps_fini = -1; asked")
	if finished > 0.0:
		scene.memory.add_time(1, finished)
	var told := {"is_home": scene is Home, "zones": {}, "is_mute": AudioServer.is_bus_mute(0), "msaa": get_window().msaa_3d, "smoothing": GameScreen.Smoothing.find_key(GameScreen.smoothing)}
	if scene is Home:
		var ball: Vector3 = scene.get_node("Boule").global_position
		told.merge({
			"place": scene.place, "is_still": scene.is_still(), "is_ready": scene.get("loader" if "loader" in scene else "_loader").is_ready, "has_sheet": scene._sheet != null, "ball": [ball.x, ball.z], "way_s": scene._way_s,
			"islet": scene._ball.get_islet(), "card": scene.get_node("FeuilleNiveau")._level_name if scene._sheet else "", "is_play_shown": scene.get_node("AccueilBoutons/Jouer").visible,
			"ball_id": scene.memory.ball_id, "balls": scene.memory.balls, "times": scene.memory.best_times(1).map(func(kept: Dictionary) -> float: return kept.time_s),
			"stage": scene.memory.stage, "look": _find_look(scene.get_node("Boule").material_override), "sound_off": scene.get_node("AccueilBoutons/Son").is_off,
		})
		told.doors = {}  # x of the bridge of each islet
		for islet in HomePlaces.ISLETS:
			told.doors[islet] = HomePlaces.STAGES[scene.memory.stage][islet].x + HomePlaces.BRIDGE_SIDE_M
		for name in Home.PLACES:
			_tell_zone(told.zones, name, scene.get_zone(name).get_center())
		for tile in scene.get_node("FeuilleAtelier/Papier/Boules").get_children():
			_tell_zone(told.zones, "boule_" + tile.id, tile.get_global_rect().get_center())
	else:
		told.merge({
			"has_sheet": scene.get_node("Resultat").visible, "note": scene.get_node("Resultat")._note, "time_s": scene._time_s,
			"look": _find_look(scene.get_node("Bille/Dessin").get_active_material(0)), "sound_off": scene.get_node("EcranJeu/Son").is_off,
		})
	var buttons := HOME_BUTTONS if scene is Home else GAME_BUTTONS
	for name: String in buttons:
		_tell_zone(told.zones, name, scene.get_node(buttons[name]).get_global_rect().get_center())
	told.is_loading = _is_loading()
	if scene is not Home and JavaScriptBridge.eval("!!window.au_mat"):  # the return is timed without playing the whole level
		scene.get_node("Bille").go_to(scene.level.finish.place)
	if scene is not Home:
		_visit(scene)
	JavaScriptBridge.eval("window.accueil = %s" % JSON.stringify(told), true)


func _visit(game: Node) -> void:
	var share: Variant = JavaScriptBridge.eval("var asked = window.visite ?? -1; window.visite = -1; asked")
	if share >= 0.0:
		var points: Array[Vector3] = game.level.get_points()
		var i := mini(int(share * points.size()), points.size() - 2)
		var way := points[i + 1] - points[i]
		game.get_node("Bille").go_to(points[i])
		game.get_node("Camera").place_behind(atan2(-way.x, -way.z))
	if JavaScriptBridge.eval("var hit = !!window.choc; window.choc = false; hit"):
		game.get_node("Choc").play(game.get_node("Bille").global_position, Vector3.BACK, 12.0)


## Once it is drawn.
func _note_picture() -> void:
	var scene := get_tree().current_scene
	if scene:
		var is_ready: bool = scene is Home and scene.get("loader" if "loader" in scene else "_loader").is_ready
		JavaScriptBridge.eval("(window.images ??= []).push([performance.now(), %s, %s, %s])" % [scene is Home, is_ready, _is_loading()], true)


func _tell_zone(zones: Dictionary, name: String, at: Vector2) -> void:
	var share := at / get_viewport().get_visible_rect().size
	zones[name] = [share.x, share.y]


## The name of the ball that has this look.
func _find_look(look: Material) -> String:
	for id: String in Balls.NAMES:
		if Balls.get_look(id) == look:
			return id
	return ""


## Until the fade: from there the finger plays.
func _is_loading() -> bool:
	var passage := get_tree().root.get_node_or_null("Chargement")
	return passage != null and passage.get_child(0).is_processing_input()
