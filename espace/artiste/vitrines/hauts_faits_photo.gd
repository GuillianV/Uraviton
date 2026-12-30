# The souvenir pictures of the second board of the feats (espace/artiste/hauts_faits.md): the ball where nobody expects it, in the real level. Invented feats.
# TAILLES=900x900 python espace/artiste/regarder.py DOSSIER res://vitrines/hauts_faits_photo.tscn 0.4,0.9,1.4 "sur=objets/sapin,7,-284,40;..."
# Each one: file, x, z of a thing of the island, side the camera looks from in degrees [, metres away, height of the eye]. One each half second.
# file « eau »: the ball floats there.
extends "res://vitrines/vivant.gd"

const EACH_S := 0.5

var _shots: Array[PackedStringArray] = []
var _eye := Camera3D.new()


func _ready() -> void:
	super()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("sur="):
			for shot in argument.trim_prefix("sur=").split(";"):
				_shots.append(shot.split(","))
	_game.get_node("EcranJeu").hide()
	_game.get_node("Camera").set_physics_process(false)
	add_child(_eye)
	_eye.fov = 38.0
	_eye.make_current()


func _physics_process(delta: float) -> void:
	_time_s += delta
	_eye.make_current()
	var now := mini(int(_time_s / EACH_S), _shots.size() - 1)
	if now == _shown:
		return
	_shown = now
	var shot := _shots[now]
	var top := Vector3(shot[1].to_float(), -1.0, shot[2].to_float())
	if shot[0] != "eau":
		top = _find_top(shot[0], top)
	var away := shot[4].to_float() if shot.size() > 4 else 7.0
	var up := shot[5].to_float() if shot.size() > 5 else 1.0
	var ball: Node3D = _game.get_node("Bille")
	ball.go_to(top + Vector3.UP * Level.BALL_RADIUS_M * 0.92)
	ball.rotation = Vector3(0.5, deg_to_rad(shot[3].to_float()) + 0.5, 0.3)
	var out := Vector3.BACK.rotated(Vector3.UP, deg_to_rad(shot[3].to_float()))
	_eye.look_at_from_position(ball.position + out * away + Vector3.UP * up, ball.position + Vector3.DOWN * away * 0.1)
	_eye.reset_physics_interpolation()


## The highest point of the thing of this kind nearest to this place.
func _find_top(file: String, near: Vector3) -> Vector3:
	var best: Array = []
	for thing: Array in JSON.parse_string(FileAccess.get_file_as_string("res://art/ile_vivante/decor.json")).objets:
		if thing[0] == file and (not best or Vector2(thing[1][0] - near.x, thing[1][2] - near.z).length() < Vector2(best[1][0] - near.x, best[1][2] - near.z).length()):
			best = thing
	var model: Node3D = load("res://art/%s.glb" % file).instantiate()
	var part: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	var place: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(best[2])).scaled(Vector3.ONE * best[3]), Vector3(best[1][0], best[1][1], best[1][2])) * part.transform
	var top := Vector3(0, -INF, 0)
	for point in part.mesh.get_faces():
		if (place * point).y > top.y:
			top = place * point
	model.free()
	return top
