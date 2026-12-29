# Tells the page around the game what happens, so that the team sees where the player falls or stops.
# Journal.note("chute", {"niveau": 1, "x": 3.2, "y": -5.0, "z": 12.0})
extends Node

const KINDS := ["pret", "debut", "chute", "reussite", "abandon", "images"]
const FPS_PERIOD_S := 10.0

var _since_fps_s := 0.0


func _ready() -> void:
	note("pret")


func _process(delta: float) -> void:
	_since_fps_s += delta
	if _since_fps_s >= FPS_PERIOD_S:
		_since_fps_s = 0.0
		note("images", {"par_seconde": Engine.get_frames_per_second()})


## details : niveau, x, y, z, duree, par_seconde. Des nombres seulement, le reste est refusé par le site.
func note(kind: String, details: Dictionary = {}) -> void:
	assert(kind in KINDS)
	var line := {"kind": kind, "t": snappedf(Time.get_ticks_msec() / 1000.0, 0.01)}
	line.merge(details)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.parent.postMessage({uraviton: %s}, window.location.origin)" % JSON.stringify(line), true)
	else:
		print("JOURNAL ", JSON.stringify(line))
