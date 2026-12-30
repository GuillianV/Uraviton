# Added as an autoload to an exported copy of the game by menu.py. Tells the page what is shown (window.etat), and plays the level with the simulated thumb (joueur.gd).
# The thumb touches the canvas of the page with DOM touch events: the same door as a finger. The page asks with window.ordre = {"pouce": "bon", "graine": 1, "sans_3d": true}.
extends Node

const Thumb := preload("res://essais/joueur.gd")
const TICKS_PER_TOUCH := 2
const RETURN_M := 1.0  # further than this in one step: the ball was put back
const MAST_AWAY_M := 1.5
const HOME_ZONES := {
	"jouer": "AccueilBoutons/Jouer", "roue": "AccueilBoutons/Roue", "son": "AccueilBoutons/Son", "ilot_jouer": "FeuilleNiveau/Papier/Principal",
	"atelier_choisir": "FeuilleAtelier/Papier/Principal", "atelier_retour": "FeuilleAtelier/Papier/Retour", "arbre_retour": "FeuilleArbre/Papier/Retour",
}
const GAME_ZONES := {"son": "EcranJeu/Son", "recommencer": "EcranJeu/Recommencer", "fin_recommencer": "Resultat/Papier/Principal", "fin_retour": "Resultat/Papier/Retour"}

var _order := {}
var _thumb: Thumb
var _level: Level
var _was_down := false
var _tick := 0
var _before := Vector3.ZERO
var _notice_at := -1  # when the thumb sees that the ball is back
var _mast_m := INF
var _lifts := 0  # the same, for a ball put in the air
var _pushed := Vector2.ZERO  # all that the ball was given by a finger, in pixels of the phone
var _pushed_px := 0.0  # the same, whatever the way
var _masts := 0  # how many times the page asked for the end of the game
var _placed := 0  # how many times the page put the ball of the island somewhere: window.ordre.pose = {"fois": 1, "x": 0.0, "z": 0.0}
var _cards: Array[Dictionary] = []  # each time the card of an islet came or went, with what the ball and the finger did then
var _has_card := false
var _most := {"niveaux": 0, "scenes": 0, "billes": 0}  # at the same time, since the page opened


func _process(_delta: float) -> void:
	var told: Variant = JavaScriptBridge.eval("JSON.stringify(window.ordre || {})")
	_order = JSON.parse_string(told) if told else {}
	get_viewport().disable_3d = _order.get("sans_3d", false)
	GameScreen._fxaa.visible = GameScreen.smoothing == GameScreen.Smoothing.FXAA and not get_viewport().disable_3d  # else it still corrects a whole empty screen, too slow here
	var scene := get_tree().current_scene
	if not scene:
		return
	var is_home := scene is Home
	var state := {"ile": is_home, "zones": {}, "muet": AudioServer.is_bus_mute(0), "ecran": _get_loading()}
	var zones := HOME_ZONES if is_home else GAME_ZONES
	for name: String in zones:
		var button: Control = scene.get_node(zones[name])
		state.zones[name] = _tell_zone(button.get_global_rect(), button.is_visible_in_tree())
	if is_home:
		for name in Home.PLACES:
			state.zones[name] = _tell_zone(scene.get_zone(name), not scene.place)
		for tile in scene.get_node("FeuilleAtelier/Papier/Boules").get_children():
			state.zones["boule_" + tile.id] = _tell_zone(tile.get_global_rect(), tile.is_visible_in_tree())
		_watch_card(scene)
		var ball: HomeBall = scene._ball
		var foot: Vector2 = get_window().get_final_transform() * scene._camera.unproject_position(ball.global_position) / DisplayServer.screen_get_scale()
		state.merge({"cartes": _cards, "doigt": scene._finger, "repos_s": scene._rest_s, "roule_seule": ball._way != null, "ou": {"x": ball._place.x, "z": ball._place.y, "ilot": ball.get_islet(), "terre": scene._places.is_on_land(ball._place), "px": foot.x, "py": foot.y}})
		state.merge({"lieu": scene.place, "feuille": scene._sheet != null, "calme": scene.is_still(), "pret": scene.loader.is_ready, "etape": scene.memory.stage,
			"boule_mps": scene._ball.speed.length(), "boule": scene.memory.ball_id, "boules": scene.memory.balls, "succes": scene.memory.feats, "temps": scene.memory.best_times(1).map(func(kept: Dictionary) -> float: return kept.time_s)})
	else:
		var ball: RigidBody3D = scene.get_node("Bille")
		state.merge({"feuille": scene.get_node("Resultat").visible, "note": scene.get_node("Resultat")._note, "sourde": scene.get_node("Resultat")._is_deaf, "chrono": scene._time_s, "part": scene._is_running, "fini": scene._is_finished,
			"bille": [ball.global_position.x, ball.global_position.y, ball.global_position.z], "vitesse": ball.linear_velocity.length(), "look": _find_look(ball.get_node("Dessin").get_active_material(0))})
	_count()
	var push := {"px": _pushed_px, "x": _pushed.x, "y": _pushed.y}
	state.merge({"lissage": GameScreen.smoothing, "toile": [get_window().size.x, get_window().size.y], "pousse": push, "plus": _most, "noeuds": Performance.get_monitor(Performance.OBJECT_NODE_COUNT), "objets": Performance.get_monitor(Performance.OBJECT_COUNT),
		"ressources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), "video_mo": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6, "par_seconde": Engine.get_frames_per_second()})
	JavaScriptBridge.eval("window.etat = %s" % JSON.stringify(state), true)


## Seen at each picture: a card that comes and goes between two looks of the page is told too.
func _watch_card(home: Home) -> void:
	var pose: Dictionary = _order.get("pose", {})
	if int(pose.get("fois", 0)) > _placed:
		_placed = int(pose.fois)
		home._free_ball()  # as a push does: no card is left from before
		home._ball._way = null
		home._ball.speed = Vector2.ZERO
		home._ball._place = home._places.keep_in(Vector2(pose.x, pose.z))
		home._ball._put()
	var has_card := home.place in Home.LEVELS and home._sheet != null
	if has_card != _has_card:
		_has_card = has_card
		_cards.append({"ms": Time.get_ticks_msec(), "ouvre": has_card, "mps": home._ball.speed.length(), "doigt": home._finger, "x": home._ball._place.x, "z": home._ball._place.y, "ilot": home._ball.get_islet()})


## In pixels of the page, whatever the screen: the middle, is it shown, the size.
func _tell_zone(zone: Rect2, is_shown: bool) -> Array:
	var on_page := get_window().get_final_transform() * zone
	var density := DisplayServer.screen_get_scale()
	var middle := on_page.get_center() / density
	return [middle.x, middle.y, is_shown, on_page.size.x / density, on_page.size.y / density]


## The loading screen: "plein" while it takes the fingers, "fondu" while it goes away, "" without it.
func _get_loading() -> String:
	var passage := get_tree().root.get_node_or_null(LoadingPassage.NAME)
	if not passage or not passage.get_child_count():
		return ""
	return "plein" if passage.get_child(0).is_processing_input() else "fondu"


func _count() -> void:
	var counts := {"niveaux": 0, "scenes": 0, "billes": get_tree().get_nodes_in_group("bille").size()}
	for scene in get_tree().root.get_children():
		if scene is Home or scene.has_node("EcranJeu"):
			counts.scenes += 1
			counts.niveaux += scene.get_children().filter(func(child: Node) -> bool: return child is Level).size()
	for name: String in counts:
		_most[name] = maxi(_most[name], counts[name])


func _find_look(look: Material) -> String:
	for id: String in Balls.NAMES:
		if Balls.get_look(id) == look:
			return id
	return ""


# --- The thumb

func _physics_process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene and scene.has_node("Bille"):  # this node comes before the game: the ball has not taken it yet
		_pushed += scene.get_node("Bille")._waiting_travel
		_pushed_px += scene.get_node("Bille")._waiting_travel.length()
	if int(_order.get("hauts", 0)) > _lifts and scene and not scene is Home:
		_lifts = int(_order.hauts)
		scene.get_node("Bille").global_position += Vector3.UP * float(_order.get("haut_m", 8.0))
	if int(_order.get("mats", 0)) > _masts and scene and not scene is Home and scene._is_running:
		_masts = int(_order.mats)
		scene.get_node("Bille").go_to(scene.level.finish.place)  # to look at the end of a game without playing it
	if not _order.get("pouce") or not scene or scene is Home or scene._is_finished or not scene.level:
		_stop()
		return
	var ball: RigidBody3D = scene.get_node("Bille")
	if not _thumb:
		_level = scene.level
		var dice := RandomNumberGenerator.new()
		dice.seed = int(_order.get("graine", 1))
		_thumb = Thumb.new()
		_thumb.setup(_order.pouce, dice, ball)
		_thumb.set_path(_level.get_points(""), true)
		_before = ball.global_position
		_tick = 0
		_notice_at = -1
		_mast_m = INF
	var page := Vector2(get_window().size) / DisplayServer.screen_get_scale()  # the thumb stays on the glass, on its right side
	var left := maxf(page.x - 370.0, 10.0)
	_thumb.finger_area = Rect2(left, 60.0, minf(350.0, page.x - left - 10.0), minf(580.0, page.y - 85.0))
	_thumb.screen_px = Vector2(minf(360.0, page.x - 30.0), minf(600.0, page.y - 65.0))
	_tick += 1
	if ball.global_position.distance_to(_before) > RETURN_M:
		_thumb.remember_fall(Vector2(_before.x, _before.z))
		_notice_at = _tick + int(_thumb.profile.reaction_s * 120.0)
		_mast_m = INF
	_before = ball.global_position
	if _tick == _notice_at:
		_thumb.find_leg_again()
	var away_m: float = Vector2(ball.global_position.x - _level.finish.place.x, ball.global_position.z - _level.finish.place.z).length()
	_mast_m = minf(_mast_m, away_m)
	if _mast_m < 10.0 and away_m > _mast_m + MAST_AWAY_M:
		_mast_m = INF
		_thumb.come_back_to_end()
	if _tick % TICKS_PER_TOUCH:
		return
	var travel := _thumb.play()
	if travel != Vector2.ZERO and not _was_down:
		_touch("start", _thumb.finger - travel)
		_was_down = true
	if travel != Vector2.ZERO:
		_touch("move", _thumb.finger)
	if _was_down and not _thumb.is_down:
		_touch("end", _thumb.finger)
		_was_down = false


func _stop() -> void:
	if _was_down:
		_touch("end", _thumb.finger)
	_was_down = false
	_thumb = null


func _touch(kind: String, at: Vector2) -> void:
	JavaScriptBridge.eval("""(() => { const c = document.querySelector('canvas'), t = new Touch({identifier: 7, target: c, clientX: %f, clientY: %f});
		c.dispatchEvent(new TouchEvent('touch%s', {changedTouches: [t], touches: %s, targetTouches: %s, bubbles: true, cancelable: true})) })()""" % [at.x, at.y, kind, "[]" if kind == "end" else "[t]", "[]" if kind == "end" else "[t]"], true)
