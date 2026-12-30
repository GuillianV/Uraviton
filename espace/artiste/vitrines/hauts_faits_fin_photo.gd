# The photo of the feat just won, in front of the end of the game.
extends Control

const CARD := Vector2(200.0, 232.0)
const PICTURE := 176.0

var picture: Texture2D


func _draw() -> void:
	var margin := (CARD.x - PICTURE) / 2.0
	draw_set_transform(Vector2(size.x * 0.32, 176.0), deg_to_rad(-5.0))
	draw_rect(Rect2(-CARD / 2.0 + Vector2(5, 8), CARD), Color(0.05, 0.12, 0.22, 0.28))
	draw_rect(Rect2(-CARD / 2.0, CARD), Color("ffffff"))
	draw_texture_rect(picture, Rect2(-CARD / 2.0 + Vector2(margin, margin), Vector2.ONE * PICTURE), false)
