# M060, trial: the first turn in three versions. version=A, the v7. B: fuller, same lights. C: like B, light of the still things baked in Blender.
# Two checks: D is B with the shadow of the ball only, nothing baked; E is D on the baked ground of C.
# Other arguments: those of ile.gd (a=, compte=, vue=, oeil=).
extends "res://vitrines/ile.gd"

const ISLANDS := {"B": "fournie", "C": "cuite", "D": "fournie", "E": "sol"}


func _ready() -> void:
	var version := "A"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("version="):
			version = argument.get_slice("=", 1)
	super()
	if version == "A":
		return
	var old := _game.level.find_child("Ile", true, false) as Node3D
	var island: Node3D = load("res://vitrines/cuisson/ile_%s.gd" % ISLANDS[version]).new()
	old.add_sibling(island)
	for part in old.get_children():
		if part is not MultiMeshInstance3D:
			part.reparent(island)
	old.free()
	if version in ["C", "E"]:
		island.bake_ground(_game.level)
	if version in ["D", "E"]:
		for part: GeometryInstance3D in _game.level.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
