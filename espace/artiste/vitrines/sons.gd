# Plays every sound, one after the other, and says each on the console: listened to by espace/artiste/ecouter.py in a browser.
extends Node

const STEP_S := 1.2


func _ready() -> void:
	await _step("silence", func() -> void: pass)
	for material: String in $Sons.ROLLS:
		for speed: float in [3.0, 12.0]:
			await _step("roule %s %d m/s" % [material, speed], func() -> void: $Sons.roll(speed, material))
	await _step("arrêt", func() -> void: $Sons.roll(0.0, ""))
	for speed: float in [0.5, 3.0, 8.0, 15.0]:
		await _step("choc %.1f m/s" % speed, func() -> void: $Sons.hit(speed))
	await _step("tout ensemble", func() -> void:
		$Sons.roll(12.0, "granit")
		$Sons.hit(15.0))
	await _step("arrêt", func() -> void: $Sons.roll(0.0, ""))
	for gap_s: float in [0.0, 0.03, 0.1]:
		for i in 3:  # the bonks are drawn at random
			await _step("deux chocs, %.2f s" % gap_s, func() -> void: _hit_twice(gap_s))
	await _step("deux chocs et granit", func() -> void:
		$Sons.roll(12.0, "granit")
		_hit_twice(0.03))
	AudioServer.set_bus_mute(0, true)
	await _step("son coupé", func() -> void: $Sons.hit(15.0))
	print("ETAPE fin")


func _step(what: String, action: Callable) -> void:
	print("ETAPE ", what)
	action.call()
	await get_tree().create_timer(STEP_S).timeout


func _hit_twice(gap_s: float) -> void:
	$Sons.hit(15.0)
	if gap_s > 0.0:
		await get_tree().create_timer(gap_s).timeout
	$Sons.hit(15.0)
