# What the game does with the size of the screen, the same in the level and on the island. It holds while the phone is folded, unfolded or turned.
# The buttons: 390 pixels wide on an upright phone, as they were drawn. On a larger screen they stay the size of a thumb, and the game shows more around them.
# The picture: a screen wider in proportion than 390 x 665 shows the height of 390 x 665, and more on its sides.
extends Node

## How the edges of the 3D picture are smoothed. FXAA corrects the finished picture (fxaa.gdshader); MSAA_4X measures each point four times: finer on the grass, and twice as long to draw on the phones of the user.
enum Smoothing { NONE, FXAA, MSAA_4X }
const SMOOTHING := Smoothing.FXAA  # the only line to change

const WIDTH := 390.0
const WIDEST_HEIGHT := 665.0  # of the picture, on every screen wider in proportion than 390 x 665
const LARGEST_SCALE := 1.2  # pixels of the phone in one of the game: beyond, the buttons are too big for a thumb. The least scale comes from project.godot: 390 x 480 always fits
## Under this, one second after the other, the game cannot be played: a push is seen late, and under 15 the physics itself slows down. Above, the smooth edges stay.
const SLOW_FPS := 25.0
const SLOW_SECONDS := 5
## The browser does not tell the rate of the screen. It gives the time of each picture: two that follow each other without a miss give the rate.
const COUNT_PICTURES := "window.uravitonGaps = []; (function (last) { requestAnimationFrame(function see(now) { if (last) uravitonGaps.push(now - last); last = now; if (uravitonGaps.length < 3600) requestAnimationFrame(see) }) })(0)"
## In pictures per second. The shortest gap that came back many times: a few alone may be errors. No screen is under 28: that is the game being slow. 0: not known.
const FIND_RATE := "(function () { var gaps = uravitonGaps.filter(gap => gap > 2 && gap < 36).sort((a, b) => a - b); if (gaps.length < 120) return 0; for (var short of gaps) { var alike = gaps.filter(gap => Math.abs(gap - short) < 0.15 * short); if (alike.length >= 20) return 1000 * alike.length / alike.reduce((a, b) => a + b) } return 0 })()"
const LONGEST_RATE_WAIT_S := 10

## Pixels of the screen in one of the phone.
var density := 1.0:
	set(value):
		density = value
		_limit_scale()

## The one in use: SMOOTHING, until the game is too slow.
var smoothing := SMOOTHING:
	set(value):
		smoothing = value
		get_window().msaa_3d = Viewport.MSAA_4X if value == Smoothing.MSAA_4X else Viewport.MSAA_DISABLED
		_fxaa.visible = value == Smoothing.FXAA

## Whether a game tells its pace to watch_pace. Not here: a game that is filmed or tested is slow for other reasons.
var is_pace_watched := OS.has_feature("web")

var _fxaa: CanvasLayer = preload("fxaa.gd").new()
var _second_began_s := 0.0
var _last_picture_s := 0.0
var _picture_count := 0  # in this second
var _slow_counts: Array[int] = []  # of the slow seconds that follow each other


func _ready() -> void:
	add_child(_fxaa)
	smoothing = SMOOTHING
	density = DisplayServer.screen_get_scale()
	get_window().size_changed.connect(_limit_scale)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(COUNT_PICTURES, true)


## What the cameras show, in pixels of a screen 390 wide: 390 x its height on an upright phone, 665 high and wider on the others.
func get_frame() -> Vector2:
	var screen := Vector2(get_window().size)
	if screen.x * WIDEST_HEIGHT <= screen.y * WIDTH:
		var canvas := get_window().get_visible_rect().size  # its height has no decimals
		return Vector2(WIDTH, WIDTH * canvas.y / canvas.x)
	return Vector2(WIDEST_HEIGHT * screen.x / screen.y, WIDEST_HEIGHT)


## Pixels of the phone in one of the game.
func get_phone_scale() -> float:
	return get_window().get_final_transform().get_scale().x / density


## Wider than high: what comes from the bottom of the screen goes to its right side, near the thumb, and leaves the picture in view.
func is_lying() -> bool:
	return get_window().size.x > get_window().size.y


## A button or a sheet at the bottom of the screen, never wider than on a phone: in the middle, or on the right of a screen that lies.
func lay_bar(bar: Control, side_gap: float) -> void:
	var width := WIDTH - 2.0 * side_gap
	var anchor := 1.0 if is_lying() else 0.5
	bar.anchor_left = anchor
	bar.anchor_right = anchor
	bar.offset_left = -side_gap - width if is_lying() else -width / 2.0
	bar.offset_right = bar.offset_left + width


## Once per opening, when the page has given its size to the window. The site only takes the names it knows: see docs/developpeur/conduite.md, « Les tailles d'écran ».
func note_phone() -> void:
	var rate := 0.0
	for second in LONGEST_RATE_WAIT_S if OS.has_feature("web") else 0:
		await get_tree().create_timer(1.0).timeout
		rate = JavaScriptBridge.eval(FIND_RATE, true)
		if rate:
			break
	var size := Vector2(get_window().size) / density
	var details := {"largeur": roundf(size.x), "hauteur": roundf(size.y), "x": snappedf(get_phone_scale() * density, 0.01), "y": snappedf(density, 0.01)}
	if rate:
		details.z = roundf(rate)
	Journal.note("pret", details)


## At each picture of a game, with the time of the clock. The edges are no longer smoothed when the game cannot be played: once, and for good until the game is opened again.
func watch_pace(is_playing: bool, now_s: float) -> void:
	if smoothing == Smoothing.NONE:
		return
	var is_cut := now_s - _last_picture_s > 1.0  # the page was hidden, or something was loading
	_last_picture_s = now_s
	if not is_playing or is_cut:
		_second_began_s = now_s
		_picture_count = 0
		_slow_counts.clear()
		return
	_picture_count += 1
	if now_s - _second_began_s < 1.0:
		return
	if _picture_count / (now_s - _second_began_s) < SLOW_FPS:
		_slow_counts.append(_picture_count)
	else:
		_slow_counts.clear()
	_second_began_s = now_s
	_picture_count = 0
	if _slow_counts.size() >= SLOW_SECONDS:
		smoothing = Smoothing.NONE
		var sum := _slow_counts.reduce(func(total: int, count: int) -> int: return total + count) as int
		Journal.note("images", {"par_seconde": roundi(sum / float(SLOW_SECONDS)), "x": 0})


func _limit_scale() -> void:
	var window := get_window()
	var free_scale := minf(window.size.x / float(window.content_scale_size.x), window.size.y / float(window.content_scale_size.y))
	var factor := minf(LARGEST_SCALE * density / free_scale, 1.0)
	if not is_equal_approx(factor, window.content_scale_factor):
		window.content_scale_factor = factor
