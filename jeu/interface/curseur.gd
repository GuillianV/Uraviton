# One setting: a word, its value, a line to slide on. The whole zone answers to the finger, not only the knob.
class_name SettingSlider
extends TouchZone

const TEXT_SIZE := 16
const LINE_WIDTH := 8.0
const KNOB_RADIUS := 11.0
const SIDE := 15.0  # from the side of the zone to the end of the line
const BASE_Y := 16.0
const LINE_Y := 33.0  # 3 pixels between the tail of a « g » and the knob

signal changed(value: float)

var _label := ""
var _min := 0.0
var _max := 1.0
var _step := 0.0
var _value := 0.0


func show_setting(setting: Dictionary) -> void:
	_label = setting.label
	_min = setting.min
	_max = setting.max
	_step = setting.step
	_value = setting.value
	queue_redraw()


func _follow(place: Vector2) -> void:
	var share := clampf((place.x - SIDE) / (size.x - 2.0 * SIDE), 0.0, 1.0)
	var value := clampf(_min + snappedf(share * (_max - _min), _step), _min, _max)
	if not is_equal_approx(value, _value):
		_value = value
		queue_redraw()
		changed.emit(value)


func _draw() -> void:
	var written := ("%.*f" % [step_decimals(_step), _value]).replace(".", ",")
	var width := FONT.get_string_size(written, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x
	draw_string(FONT, Vector2(SIDE - 6.0, BASE_Y), _label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 2.0 * SIDE - width, TEXT_SIZE, NIGHT)
	draw_string(FONT, Vector2(size.x - SIDE + 6.0 - width, BASE_Y), written, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE, NIGHT)
	var knob := Vector2(lerpf(SIDE, size.x - SIDE, inverse_lerp(_min, _max, _value)), LINE_Y)
	_draw_plate(Rect2(SIDE - 4.0, LINE_Y - LINE_WIDTH / 2.0, size.x - 2.0 * SIDE + 8.0, LINE_WIDTH), SAND, LINE_WIDTH / 2.0)
	_draw_plate(Rect2(SIDE - 4.0, LINE_Y - LINE_WIDTH / 2.0, knob.x - SIDE + 4.0, LINE_WIDTH), NIGHT, LINE_WIDTH / 2.0)
	draw_circle(knob, KNOB_RADIUS, NIGHT, true, -1.0, true)
	draw_circle(knob, KNOB_RADIUS - 3.0, YELLOW if is_held else CREAM, true, -1.0, true)
