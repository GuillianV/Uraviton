extends Node3D
func _ready() -> void:
	var p: PlayerSettings = $Principal.player_settings
	var found: float = $Principal/Bille.settings.wall_bounce
	if JavaScriptBridge.eval("location.search") == "?change":
		p.change("wall_bounce", 0.9)
	JavaScriptBridge.eval("window.trouve = %f; window.apres = %f" % [found, $Principal/Bille.settings.wall_bounce], true)
