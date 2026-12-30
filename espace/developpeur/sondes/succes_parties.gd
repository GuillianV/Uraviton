# Which feats the games of the user give, if each session began with a new memory: their places, ten each second, go through the watcher of the game (jeu/regles/succes.gd) with the falls and the finishes of the journal.
# godot --headless --path jeu --script /base/developpeur/espace/developpeur/sondes/succes_parties.gd
# Only on the tutorial: before version 4, the ball was on the test ground.
extends SceneTree

const FIRST_VERSION := 4
const JUMP_MPS := 60.0  # faster than any ball: it was put back, and the journal can say so one place too early


func _initialize() -> void:
	var level := Level.open("res://niveaux/tutoriel.json")
	root.add_child(level)
	await physics_frame
	await physics_frame
	var sessions := {}  # -> [t, kind, place or line]
	for line in _read("/avis/traces.jsonl"):
		if int(line.get("version", 0)) >= FIRST_VERSION and "poses" in line:
			for i in range(0, line.poses.size(), 11):
				sessions.get_or_add(line.session, []).append([line.poses[i], "place", Vector3(line.poses[i + 1], line.poses[i + 2], line.poses[i + 3])])
	for line in _read("/avis/parties.jsonl"):
		if line.get("session") in sessions and line.kind in ["debut", "chute", "reussite"]:
			sessions[line.session].append([line.t, line.kind, line])
	for session: String in sessions:
		var steps: Array = sessions[session]
		steps.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		print("PARTIE ", session)
		_replay(level, steps)
	quit(0)


func _replay(level: Level, steps: Array) -> void:
	var watcher := FeatWatcher.new(level, RID())
	var now := [0.0]
	var is_playing := false
	var old := Vector3.INF
	var owned: Array[String] = []
	for step: Array in steps:
		var delta: float = step[0] - now[0]
		now[0] = step[0]
		match step[1]:
			"debut":
				watcher.begin()
				is_playing = true
			"chute":
				print("  %6.1f s : (chute)" % now[0])
				watcher.fall()
			"reussite":
				print("  %6.1f s : (arrivée en %.2f s)" % [now[0], step[2].duree])
				var given := watcher.finish(step[2].duree, owned)
				print("           réussis : %s ; nouveaux : %s" % [", ".join(watcher.done), ", ".join(given) if given else "rien"])
				owned.append_array(given)
				is_playing = false
			"place":
				if old != Vector3.INF and old.distance_to(step[2]) > JUMP_MPS * delta:
					watcher._forget()
				old = step[2]
				if is_playing:
					watcher.look(step[2], delta)


func _read(path: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	for text in FileAccess.get_file_as_string(path).split("\n", false):
		var line: Variant = JSON.parse_string(text)
		if line is Dictionary:
			lines.append(line)
	return lines
