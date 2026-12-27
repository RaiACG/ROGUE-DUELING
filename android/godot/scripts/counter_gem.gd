class_name CounterGem
extends Control
## The counters on a card: a cut gem at its corner with their number, which jumps whenever it changes.

const RADIUS := 14.0
const SIDES := 6
const TABLE := 0.62 # the flat top of the gem, by its radius
const LETTERS := 16
const OUTLINE := 5
const STONE := Color(0.3, 0.42, 1.0)
const GLOW := Color(0.45, 0.6, 1.0, 0.09)
const GLOW_RINGS := 4
const GLOW_STEP := 2.6
const LIGHT_FROM := Vector2(-0.6, -0.8)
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


func _jump() -> void:
	if not is_inside_tree():
		return
	scale = Vector2.ONE * JUMP
	create_tween().tween_property(self, "scale", Vector2.ONE, JUMP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	for ring in GLOW_RINGS:
		draw_circle(Vector2.ZERO, RADIUS + (ring + 1) * GLOW_STEP, GLOW)
	var rim := PackedVector2Array()
	var table := PackedVector2Array()
	for i in SIDES:
		var way := Vector2.UP.rotated(TAU * i / SIDES)
		rim.append(way * RADIUS)
		table.append(way * RADIUS * TABLE)
	for i in SIDES:
		var next := (i + 1) % SIDES
		var lit := (rim[i] + rim[next]).normalized().dot(LIGHT_FROM)
		var facet := STONE.lightened(lit * 0.7) if lit > 0 else STONE.darkened(-lit * 0.65)
		draw_colored_polygon(PackedVector2Array([rim[i], rim[next], table[next], table[i]]), facet)
	draw_colored_polygon(table, STONE.darkened(0.45))
	rim.append(rim[0])
	draw_polyline(rim, Hud.GOLD, 1.6, true)
	var font := Hud.FONT
	var words := str(count)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
	var at := Vector2(-wide / 2, (font.get_ascent(LETTERS) - font.get_descent(LETTERS)) / 2)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS, OUTLINE, Color(0.01, 0.02, 0.08, 0.95))
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS)
