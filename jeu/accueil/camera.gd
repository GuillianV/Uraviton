# The camera of the home island: one view of the whole island, one of each place above its sheet, and the ways between them.
# Sizes in pixels are those of a screen 390 wide. A view: {place: Transform3D, focal_px: float}.
class_name HomeCamera
extends Camera3D

const WIDTH_PX := 390.0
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


func _init() -> void:
	keep_aspect = KEEP_WIDTH


func get_island_view(height_px: float) -> Dictionary:
	var share := inverse_lerp(HEIGHTS_PX[0], HEIGHTS_PX[1], height_px)
	var pitch_deg := lerpf(ISLAND_PITCH_DEG[0], ISLAND_PITCH_DEG[1], share)
	return {"place": Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-pitch_deg)), ISLAND_FROM), "focal_px": lerpf(ISLAND_FOCAL_PX[0], ISLAND_FOCAL_PX[1], share)}


## The place in the middle of what the sheet leaves.
func get_place_view(places: HomePlaces, place: String, height_px: float, sheet_px: float) -> Dictionary:
	var shown_px := height_px - sheet_px
	var look: Dictionary = LOOKS[place][places.stage]
	return _look(places.get_marker(place).global_position, look, look.focal_px * minf(shown_px / SHOWN_PX, 1.0), height_px, shown_px)


func get_roll_view(places: HomePlaces, islet: String, height_px: float) -> Dictionary:
	return _look(places.get_marker(islet).global_position, ROLL, ROLL.focal_px, height_px, height_px * ROLL_SHOWN_PART)


static func mix(a: Dictionary, b: Dictionary, share: float) -> Dictionary:
	return {"place": a.place.interpolate_with(b.place, share), "focal_px": lerpf(a.focal_px, b.focal_px, share)}


func get_view() -> Dictionary:
	return {"place": global_transform, "focal_px": WIDTH_PX / 2.0 / tan(deg_to_rad(fov) / 2.0)}


func use(view: Dictionary) -> void:
	global_transform = view.place
	fov = rad_to_deg(2.0 * atan(WIDTH_PX / 2.0 / view.focal_px))


## Looks at the point, then turns down or up until it is in the middle of what is shown.
func _look(marker: Vector3, look: Dictionary, focal_px: float, height_px: float, shown_px: float) -> Dictionary:
	var place := Transform3D(Basis.IDENTITY, marker + look.from).looking_at(marker + look.to)
	return {"place": place.rotated_local(Vector3.RIGHT, -atan((height_px - shown_px) / 2.0 / focal_px)), "focal_px": focal_px}
