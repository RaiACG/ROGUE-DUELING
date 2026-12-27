class_name CounterGem
extends Control
## The counters on a card: a cut gem at its corner with their number, which jumps whenever it changes.

const RADIUS := 16.0
const LETTERS := 16
const OUTLINE := 5
const GLOW := Color(0.45, 0.6, 1.0, 0.09)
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


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _jump() -> void:
	if not is_inside_tree():
		return
	scale = Vector2.ONE * JUMP
	create_tween().tween_property(self, "scale", Vector2.ONE, JUMP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	for ring in GLOW_RINGS:
		draw_circle(Vector2.ZERO, RADIUS + (ring + 1) * GLOW_STEP, GLOW)
	draw_texture_rect_region(Badges.PICTURE, Rect2(-Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2), Badges.region(Badges.GEM))
	var font := Hud.FONT
	var words := str(count)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
	var at := Vector2(-wide / 2, (font.get_ascent(LETTERS) - font.get_descent(LETTERS)) / 2)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, OUTLINE, Color(0.01, 0.02, 0.08, 0.95))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS)
