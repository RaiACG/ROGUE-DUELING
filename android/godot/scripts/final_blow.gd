class_name FinalBlow
extends Control
## Both sides of the display darken and burn with light, and words run along them, while an attack is under way that would
## end the duel.

const WORDS := "FINAL BLOW   ·   "
const WIDTH := 0.055 # of the display's longer side
const LONGEST := 1.46 # by the shorter one: a longer display makes it no wider
const LETTERS := 0.5 # of that width, as everything below
const MIDDLE := 0.42 # of the words
const LINE := 0.86
const SHADE_REACH := 2.2
const GLOW_REACH := 1.3
const GLOW := 7.0 # of the line, in points
const HAIR := 1.5
const OUTLINE := 6
const PACE := 130.0 # how far they run in a second
const INK := Color(0.05, 0.02, 0.04)
const COME_TIME := 0.18
const GO_TIME := 0.22

var _font: Font
var _color: Color
var _run := 0.0
# How far the words have come in: 0 to 1.
var _shown := 0.0


func _init(font: Font, color: Color) -> void:
	_font = font
	_color = color
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	create_tween().tween_property(self, "_shown", 1.0, COME_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func leave() -> void:
	var tween := create_tween()
	tween.tween_property(self, "_shown", 0.0, GO_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_run += PACE * delta
	queue_redraw()


func _draw() -> void:
	var wide := minf(maxf(size.x, size.y), minf(size.x, size.y) * LONGEST) * WIDTH
	_draw_side(wide * (_shown - 1.0), PI / 2, wide)
	_draw_side(size.x - wide * (_shown - 1.0), -PI / 2, wide)


# The shade that grows from the display's edge at `x`, a line of light in it and the words that run along `turn`.
func _draw_side(x: float, turn: float, wide: float) -> void:
	draw_set_transform(Vector2(x, size.y / 2), turn)
	var half := size.y / 2
	_draw_band(half, 0.0, wide * SHADE_REACH, Color(INK, 0.92))
	_draw_band(half, 0.0, wide * GLOW_REACH, Color(_color, 0.5))
	var line := wide * LINE
	_draw_band(half, line, line - GLOW, Color(_color, 0.7))
	_draw_band(half, line, line + GLOW, Color(_color, 0.7))
	draw_line(Vector2(-half, -line), Vector2(half, -line), _color.lightened(0.7), HAIR)
	var letters := int(wide * LETTERS)
	var step := _font.get_string_size(WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var at := -half - fposmod(_run, step)
	var base := -wide * MIDDLE + letters * 0.36
	while at < half:
		draw_string_outline(_font, Vector2(at, base), WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, OUTLINE, INK)
		draw_string(_font, Vector2(at, base), WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, letters, _color.lightened(0.55))
		at += step


# A band from `from` to `to` above the edge that fades out toward `to`, and toward the ends of the edge.
func _draw_band(half: float, from: float, to: float, color: Color) -> void:
	var clear := Color(color, 0.0)
	for side: float in [-1.0, 1.0]:
		var corners := PackedVector2Array([Vector2(0, -from), Vector2(side * half, -from), Vector2(side * half, -to), Vector2(0, -to)])
		draw_polygon(corners, PackedColorArray([color, Color(color, color.a * 0.35), clear, clear]))
