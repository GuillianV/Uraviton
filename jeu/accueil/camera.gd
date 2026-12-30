# The camera of the home island: one view of the whole island, one of each place above its sheet, and the ways between them.
# Sizes in pixels are those of GameScreen.get_frame(), 390 wide on an upright phone. A view: {place: Transform3D, focal_px: float, aside_px: float}.
# aside_px: how far the picture is moved to the left, beside a sheet. It slides: nothing in it is turned or stretched.
class_name HomeCamera
extends Camera3D

const SHOWN_PX := 424.0  # what is left above a sheet on a screen of 844, where the looks below were drawn
const ISLAND_FROM := Vector3(0.0, 21.2, 21.5)
## The island on a short and on a tall screen.
const HEIGHTS_PX: Array[float] = [665.0, 844.0]
const ISLAND_PITCH_DEG: Array[float] = [39.5, 38.0]
const ISLAND_FOCAL_PX: Array[float] = [815.0, 905.0]
## Behind the ball that rolls: from the marker of the islet.
const ROLL := {"from": Vector3(1.7, 7.95, 18.2), "to": Vector3(0.6, 0.95, 4.2), "focal_px": 760.0}
const ROLL_SHOWN_PART := 1.04
## From the marker of the place, at each stage.
const LOOKS := {
	"atelier": [
		{"from": Vector3(1.5, 4.2, 7.5), "to": Vector3(0.0, 0.2, 0.3), "focal_px": 760.0},
		{"from": Vector3(2.65, 4.85, 10.7), "to": Vector3(-0.05, 1.2, 0.7), "focal_px": 760.0},
	],
	"arbre": [
		{"from": Vector3(-1.0, 4.2, 7.5), "to": Vector3(0.0, 0.8, 0.0), "focal_px": 780.0},
		{"from": Vector3(-1.85, 7.25, 14.2), "to": Vector3(-0.3, 2.0, 0.0), "focal_px": 780.0},
	],
	"ilot": [
		{"from": Vector3(1.4, 9.75, 13.2), "to": Vector3(0.0, 1.5, 0.2), "focal_px": 740.0},
		{"from": Vector3(1.4, 9.75, 13.2), "to": Vector3(0.0, 1.5, 0.2), "focal_px": 740.0},
	],
}

var _view := {}


func _init() -> void:
	keep_aspect = KEEP_WIDTH


func get_island_view() -> Dictionary:
	var share := inverse_lerp(HEIGHTS_PX[0], HEIGHTS_PX[1], GameScreen.get_frame().y)
	var pitch_deg := lerpf(ISLAND_PITCH_DEG[0], ISLAND_PITCH_DEG[1], share)
	return {"place": Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-pitch_deg)), ISLAND_FROM), "focal_px": lerpf(ISLAND_FOCAL_PX[0], ISLAND_FOCAL_PX[1], share), "aside_px": 0.0}


## The place in the middle of what the sheet leaves. covered: by the sheet, on the right or at the bottom, in pixels of the game.
func get_place_view(places: HomePlaces, place: String, covered: Vector2) -> Dictionary:
	covered *= GameScreen.get_frame().y / get_viewport().get_visible_rect().size.y
	var shown_px := GameScreen.get_frame().y - covered.y
	var look: Dictionary = LOOKS[place][places.stage]
	var view := _look(places.get_marker(place).global_position, look, look.focal_px * minf(shown_px / SHOWN_PX, 1.0), shown_px)
	view.aside_px = covered.x / 2.0
	return view


func get_roll_view(places: HomePlaces, islet: String) -> Dictionary:
	return _look(places.get_marker(islet).global_position, ROLL, ROLL.focal_px, GameScreen.get_frame().y * ROLL_SHOWN_PART)


static func mix(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	return {"place": a.place.interpolate_with(b.place, share), "focal_px": lerpf(a.focal_px, b.focal_px, share), "aside_px": lerpf(a.aside_px, b.aside_px, share)}


func get_view() -> Dictionary:
	return _view


func use(view: Dictionary) -> void:
	_view = view
	global_transform = view.place
	var width_px := GameScreen.get_frame().x
	if view.aside_px:
		set_frustum(near * width_px / view.focal_px, Vector2(near * view.aside_px / view.focal_px, 0.0), near, far)
	else:
		set_perspective(rad_to_deg(2.0 * atan(width_px / 2.0 / view.focal_px)), near, far)


## Looks at the point, then turns down or up until it is in the middle of what is shown.
func _look(marker: Vector3, look: Dictionary, focal_px: float, shown_px: float) -> Dictionary:
	var place := Transform3D(Basis.IDENTITY, marker + look.from).looking_at(marker + look.to)
	return {"place": place.rotated_local(Vector3.RIGHT, -atan((GameScreen.get_frame().y - shown_px) / 2.0 / focal_px)), "focal_px": focal_px, "aside_px": 0.0}
