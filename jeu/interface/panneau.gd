# The panel of settings: it shows the list it is given and tells what the finger changed. It knows nothing about the ball.
# It stays under the ball on the smallest screen, so that a setting can be changed, then felt, without closing it.
extends CanvasLayer

const COLUMN_COUNT := 2
const ROW_HEIGHT := 45.0
const BUTTONS_HEIGHT := 54.0
const TOP := 4.0

signal setting_changed(name: String, value: float)
signal reset_pressed
signal send_pressed

var _sliders := {}  # by the name of the setting

@onready var _open_button: TouchButton = $Ouvrir
@onready var _plate: TouchZone = $Plaque


func _ready() -> void:
	_plate.hide()
	_open_button.tapped.connect(_toggle)
	_plate.draw.connect(_draw_paper)
	$Plaque/Remettre.tapped.connect(reset_pressed.emit)
	$Plaque/Envoyer.tapped.connect(send_pressed.emit)


## One line for each setting: {name, label, min, max, step, value}. Called again, it shows the new values.
func show_settings(settings: Array) -> void:
	for slider: SettingSlider in _sliders.values():
		slider.queue_free()
	_sliders.clear()
	var row_count := ceili(float(settings.size()) / COLUMN_COUNT)
	$Plaque.offset_top = -(TOP + row_count * ROW_HEIGHT + BUTTONS_HEIGHT)
	for i in settings.size():
		var setting: Dictionary = settings[i]
		var slider := SettingSlider.new()
		var column := i % COLUMN_COUNT
		slider.anchor_left = float(column) / COLUMN_COUNT
		slider.anchor_right = float(column + 1) / COLUMN_COUNT
		slider.offset_top = TOP + floorf(float(i) / COLUMN_COUNT) * ROW_HEIGHT
		slider.offset_bottom = slider.offset_top + ROW_HEIGHT
		slider.show_setting(setting)
		slider.changed.connect(func(value: float) -> void: setting_changed.emit(setting.name, value))
		$Plaque.add_child(slider)
		_sliders[setting.name] = slider


func _toggle() -> void:
	_plate.visible = not _plate.visible
	_open_button.is_dark = _plate.visible


func _draw_paper() -> void:
	_plate.draw_rect(Rect2(Vector2.ZERO, _plate.size), TouchZone.CREAM)
	_plate.draw_rect(Rect2(0.0, 0.0, _plate.size.x, 2.0), TouchZone.NIGHT)
