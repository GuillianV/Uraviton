# The sounds of the ball. Made by espace/artiste/sons.py.
# roll() is called at each step with the speed on the ground and the matter under the ball, 0 in the air. hit() once for each hit.
extends Node

const ROLLS := {
	"herbe": preload("res://sons/roule_herbe.wav"),
	"granit": preload("res://sons/roule_granit.wav"),
	"quartz": preload("res://sons/roule_quartz.wav"),
	"bois": preload("res://sons/roule_bois.wav"),
	"plastique": preload("res://sons/roule_plastique.wav"),
}
const BONKS: Array[AudioStream] = [preload("res://sons/bonk_1.wav"), preload("res://sons/bonk_2.wav"), preload("res://sons/bonk_3.wav")]
# A browser plays a file 1.4 times louder than it is written (measured): a full hit over a full roll must stay under 1.
const ROLL_FULL_MPS := 12.0
const ROLL_VOLUME := 0.3  # at full speed: under the hits
const ROLL_FADE_S := 0.06  # from one matter to the next, without a cut
const ROLL_SILENCE := 0.002
const HIT_SOFTEST := 0.15
const HIT_LOUDEST := 0.6  # and all the hits together: see hit()

var _roll_players := {}
var _hit_players: Array[AudioStreamPlayer] = []  # two: a new hit does not cut the end of the last one
var _last_bonk := 0
var _roll_share := 0.0
var _roll_material := ""


func _ready() -> void:
	for material: String in ROLLS:
		_roll_players[material] = _add_player(ROLLS[material])
	for i in 2:
		_hit_players.append(_add_player(null))


func roll(speed_mps: float, material: String) -> void:
	assert(speed_mps == 0.0 or material in ROLLS)
	_roll_share = clampf(speed_mps / ROLL_FULL_MPS, 0.0, 1.0)
	_roll_material = material


## Faster: louder and lower. Never the same bonk twice in a row. The last hit makes room for the new one, so two hits never go over the top.
func hit(speed_mps: float) -> void:
	var force := ImpactForce.measure(speed_mps)
	if force == 0.0:
		return
	var player: AudioStreamPlayer = _hit_players.pop_front()
	_hit_players.append(player)
	_last_bonk = (_last_bonk + randi_range(1, BONKS.size() - 1)) % BONKS.size()
	player.stream = BONKS[_last_bonk]
	player.volume_linear = lerpf(HIT_SOFTEST, HIT_LOUDEST, force)
	player.pitch_scale = lerpf(1.15, 0.9, force)
	player.play()
	_hit_players[0].volume_linear = clampf(HIT_LOUDEST - player.volume_linear, 0.0, _hit_players[0].volume_linear)


func _process(delta: float) -> void:
	var fade := 1.0 - exp(-delta / ROLL_FADE_S)
	for material: String in _roll_players:
		var player: AudioStreamPlayer = _roll_players[material]
		var wanted := ROLL_VOLUME * _roll_share if material == _roll_material else 0.0
		var volume := lerpf(player.volume_linear, wanted, fade)
		if volume > ROLL_SILENCE:
			player.volume_linear = volume
			player.pitch_scale = lerpf(0.6, 1.35, _roll_share)
			if not player.playing:
				player.play()
		elif player.playing and wanted == 0.0:
			player.stop()
			player.volume_linear = 0.0
		else:
			player.volume_linear = volume


func _add_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_linear = 0.0
	add_child(player)
	return player
