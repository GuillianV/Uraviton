# M060, trial: the first turn filled up. Everything of the v7 stays at its place, then bands of plants follow the path.
# Same rules as the island (ile_decor.gd): nothing on the path, before the ball, before the way 30 m ahead, or in the long flight.
# The path is an argument after "--": where to write the places. Run by espace/artiste/cuisson.py
extends "../../../docs/artiste/modeles/ile_decor.gd"

const FROM_M := 0.0
const TO_M := 84.0  # metres along the main path
## [least and most metres out, metres between two things, how much of the ground is covered (0 to 1), mix of [file, share, size], sides]
const BANDS: Array[Array] = [
	[9.0, 26.0, 4.2, 0.88, [["ile/sapin_touffu", 4, 1.0], ["objets/sapin", 2, 1.4], ["ile/chene_large", 2, 0.95], ["objets/chene", 4, 1.3]]],
	[4.5, 11.0, 3.4, 0.68, [["objets/chene", 4, 1.0], ["objets/sapin", 2, 1.1], ["ile/rocher_mousse", 3, 1.0]]],
	[1.8, 15.0, 1.9, 0.68, [["objets/buisson", 8, 1.0], ["objets/rocher", 2, 0.8], ["ile/fougere", 5, 1.4], ["ile/souche_creuse", 1, 0.9]]],
	[0.6, 11.0, 1.05, 0.62, [["ile/herbes_hautes", 5, 0.95], ["objets/touffe", 7, 1.15], ["objets/fleurs", 3, 0.9], ["objets/pierres", 1, 0.9]]],
]
const LOWEST_M := -2.5  # nothing at the bottom of a hole, nor on the beach
const PATCH_M := 15.0  # size of a wood or a clearing
## Ruins: [point, metres after it, side, metres out, file, degrees from the path, size]
const RUINS: Array[Array] = [
	["depart", 25.0, -1.0, 5.0, "ile/ruine_colonne", 0.0, 1.0], ["depart", 29.0, -1.0, 7.5, "ile/ruine_mur", 90.0, 1.0], ["depart", 21.0, -1.0, 11.0, "ile/ruine_mur", 0.0, 1.1],
	["virage gauche", -9.0, 1.0, 6.0, "ile/ruine_colonne", 40.0, 1.0], ["virage gauche", 9.0, 1.0, 8.0, "ile/ruine_mur", 90.0, 1.1], ["virage gauche", 15.0, 1.0, 6.5, "ile/ruine_colonne", 0.0, 0.95],
	["depart", 14.0, 1.0, 7.0, "ile/ruine_mur", 0.0, 1.0], ["depart", 18.0, 1.0, 5.0, "ile/ruine_colonne", 0.0, 0.9],
]


func _get_target() -> String:
	return OS.get_cmdline_user_args()[0]


func _fill() -> void:
	super()
	var before := _things.size()
	var road := _level.roads[0]
	for row in RUINS:
		var slice := road.slices[road.find_slice(road.points[road.find_point(row[0])].at_m + row[1])]
		_put(row[4], slice.get_corner(row[2], row[3]), slice.right * row[2], rad_to_deg(slice.get_heading()) + row[5], row[6], "ruine")
	var noise := FastNoiseLite.new()
	noise.frequency = 1.0 / PATCH_M
	for b in BANDS.size():
		noise.seed = 40 + b
		_fill_band(BANDS[b], noise)
	_left_out.clear()  # thousands of tries: a refusal means nothing here
	print("DECOR fourni : %d objets en plus" % (_things.size() - before))


## Throws places at random over the band, and keeps those that suit.
func _fill_band(band: Array, noise: FastNoiseLite) -> void:
	var road := _level.roads[0]
	var mix: Array = []
	for part: Array in band[4]:
		for i in part[1]:
			mix.append(part)
	var tries := int((TO_M - FROM_M) * 2.0 * (band[1] - band[0]) / (band[2] * band[2]) * 6.0)
	for i in tries:
		var slice := road.slices[road.find_slice(_dice.randf_range(FROM_M, TO_M))]
		var side := -1.0 if _dice.randf() < 0.5 else 1.0
		var at := slice.get_corner(side, _dice.randf_range(band[0], band[1]))
		var part: Array = mix[_dice.randi() % mix.size()]
		if noise.get_noise_2d(at.x, at.z) * 0.9 + 0.5 > band[3] or not _is_free(at, band[2]):
			continue
		var thing := [part[0], [snappedf(at.x, 0.1), 0.0, snappedf(at.z, 0.1)], float(_dice.randi() % 360), snappedf(part[2] * _dice.randf_range(0.82, 1.2), 0.01)]
		if not _settle(thing) and thing[1][1] > LOWEST_M:
			_things.append(thing)


func _is_free(at: Vector3, gap_m: float) -> bool:
	for other: Array in _things:
		var near_m := gap_m
		if "ruine" in other[0] or "cloture" in other[0]:
			near_m = maxf(gap_m, 2.6)
		if Vector2(other[1][0] - at.x, other[1][2] - at.z).length_squared() < near_m * near_m:
			return false
	return true


func _is_big(file: String) -> bool:
	return super(file) and "touffe" not in file and "pierres" not in file
