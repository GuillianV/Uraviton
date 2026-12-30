# Widths of the texts of the feats, with the font of the game: godot --headless --path jeu --script "$PWD/espace/textes/mesurer.gd" -- "$PWD/docs/textes/hauts_faits.json"
# The game is 390 wide on every upright phone: 304 are left for a phrase after the icon, 350 without it.
extends SceneTree


func _init() -> void:
	var font: Font = load("res://interface/vegur_gras.otf")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var rows := []
	for part in ["real_secret", "examples_level", "examples_anywhere", "levels"]:
		for line: Dictionary in data[part]:
			rows.append([font.get_string_size(line["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x, line["text"].length(), line["text"]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for row: Array in rows.slice(0, 8):
		print("%.0f px, %d lettres : %s" % row)
	print("trop larges : ", rows.filter(func(row: Array) -> bool: return row[0] > 304.0).size(), " sur ", rows.size())
	quit()
