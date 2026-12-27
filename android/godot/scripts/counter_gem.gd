class_name CounterGem
extends Control
## A number at the corner of a card, which jumps whenever it changes: a cut gem tells its counters, a dark disc how many
## cards lie under it.

const RADIUS := 16.0
const LETTERS := 16
const OUTLINE := 5
const GLOWS := {Badges.GEM: Color(0.45, 0.6, 1.0, 0.09), Badges.DISC: Color(1.0, 0.8, 0.35, 0.07)}
const GLOW_RINGS := 4
const GLOW_STEP := 2.6
const JUMP := 1.9
const JUMP_TIME := 0.45

var count := 0:
	set(value):
		if value != count:
			count = value
			queue_redraw()
			_jump()

var _badge: int


func _init(badge: int) -> void:
	_badge = badge
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _jump() -> void:
	if not is_inside_tree():
		return
	scale = Vector2.ONE * JUMP
	create_tween().tween_property(self, "scale", Vector2.ONE, JUMP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	for ring in GLOW_RINGS:
		draw_circle(Vector2.ZERO, RADIUS + (ring + 1) * GLOW_STEP, GLOWS[_badge])
	draw_texture_rect_region(Badges.PICTURE, Rect2(-Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2), Badges.region(_badge))
	var font := Hud.FONT
	var words := str(count)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
	var at := Vector2(-wide / 2, (font.get_ascent(LETTERS) - font.get_descent(LETTERS)) / 2)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, OUTLINE, Color(0.01, 0.02, 0.08, 0.95))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS)
