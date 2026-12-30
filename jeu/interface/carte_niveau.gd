# The small card of a level, at the bottom of the island: its name, the three best times of the player, « Jouer ». It has no « Retour »: the finger still pushes the ball everywhere around it.
extends Sheet

const CARD_HEIGHT := 104.0
const BOTTOM_GAP := 14.0
const SIDE_GAP := 12.0
const RADIUS := 26.0
const LEFT := 18.0
const NAME_Y := 33.0
const NAME_SIZE := 26
const TIMES_Y := 72.0
const RANK_GAP := 4.0  # from a rank to its time
const TIME_GAP := 7.0  # from a time to the next rank
const TIME_SIZE := 17
const RANK_RADIUS := 10.0
const RANK_SIZE := 13

signal play_pressed

var _level_name := ""
var _times: Array[Dictionary] = []


func _ready() -> void:
	super()
	_main.tapped.connect(_answer.bind(play_pressed))


## times: what GameMemory.best_times gives, {time_s, day}, the fastest first.
func show_level(level_name: String, times: Array[Dictionary]) -> void:
	_level_name = level_name
	_times = times.slice(0, 3)
	_open(CARD_HEIGHT + BOTTOM_GAP - BUTTONS_HEIGHT, 0.0)


## The paper stops above the bottom of the screen: what is under it is not the card.
func _place(shown: float) -> void:
	super(shown)
	_paper.offset_bottom -= BOTTOM_GAP


func _lay_out() -> void:
	GameScreen.lay_bar(_paper, SIDE_GAP)


func _draw_paper() -> void:
	_paper._draw_plate(Rect2(Vector2.ZERO, _paper.size), TouchZone.CREAM, RADIUS, TouchZone.NIGHT)
	_paper._write(_level_name, Vector2(LEFT, NAME_Y), NAME_SIZE)
	if not _times:
		_paper._write("Pas encore de temps.", Vector2(LEFT, TIMES_Y), TEXT_SIZE)
	var x := LEFT
	for i in _times.size():
		var written := TimeDigits.write(_times[i].time_s)
		var end := x + 2.0 * RANK_RADIUS + RANK_GAP + _paper._measure(written, TIME_SIZE)
		if end > _main.position.x:  # three times of more than ten minutes: the best ones only
			break
		var middle := Vector2(x + RANK_RADIUS, TIMES_Y)
		_paper.draw_circle(middle, RANK_RADIUS, TouchZone.YELLOW if i == 0 else TouchZone.SAND, true, -1.0, true)
		_paper._write(str(i + 1), middle, RANK_SIZE, TouchZone.NIGHT, HORIZONTAL_ALIGNMENT_CENTER)
		_paper._write(written, middle + Vector2(RANK_RADIUS + RANK_GAP, 0.0), TIME_SIZE)
		x = end + TIME_GAP
