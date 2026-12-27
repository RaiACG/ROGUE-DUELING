class_name FighterPlate
extends ColorRect
## A duelist's name before a duel, on a plate that shoots in from their side of the display.

const SHADER := preload("res://shaders/fighter_plate.gdshader")
const HEIGHT := 84.0
const TITLE_SIZE := 38
const LEAST_TITLE := 22
const SUBTITLE_SIZE := 15
const INSET := 20.0
const TITLE_ROW := Rect2(0, 6, 0, 46)
const SUBTITLE_ROW := Rect2(0, 52, 0, 22)
const END := 58.0 # its slanted end, which no letters reach
const COME_DELAY := 0.15
const COME_TIME := 0.42
const SHINE_TIME := 0.7

var _look := ShaderMaterial.new()


## `edge`: how much of the plate lies outside the safe area; `most`: how wide the words may be.
func _init(hud: Hud, deck: Dictionary, tint: Color, right: bool, edge: float, most: float) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var letters := TITLE_SIZE
	var wide := func(words: String, font: Font, size_of: int) -> float:
		return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of).x
	while letters > LEAST_TITLE and wide.call(deck.title, hud.headline, letters) > most:
		letters -= 1
	var words := maxf(wide.call(deck.title, hud.headline, letters), wide.call(deck.subtitle, Hud.FONT, SUBTITLE_SIZE))
	size = Vector2(edge + INSET + minf(words, most) + END, HEIGHT)
	_look.shader = SHADER
	_look.set_shader_parameter("tint", tint)
	_look.set_shader_parameter("size", size)
	_look.set_shader_parameter("mirrored", float(right))
	_look.set_shader_parameter("age", 0.0)
	material = _look
	var rows := [[deck.title, letters, Color.WHITE, TITLE_ROW], [deck.subtitle, SUBTITLE_SIZE, tint.lightened(0.45), SUBTITLE_ROW]]
	for row: Array in rows:
		var label := hud.text_label(row[0], row[1], row[2])
		if row[3] == TITLE_ROW:
			label.add_theme_font_override("font", hud.headline)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.size = Vector2(minf(words, most) + 2, row[3].size.y)
		label.position = Vector2(END if right else edge + INSET, row[3].position.y)
		label.clip_text = true
		add_child(label)


## Shoots in to `rest` from beyond the display's edge.
func come(rest: Vector2, right: bool) -> void:
	position = rest + Vector2(size.x if right else -size.x, 0)
	var tween := create_tween()
	tween.tween_property(self, "position", rest, COME_TIME).set_delay(COME_DELAY).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tween.tween_property(_look, "shader_parameter/age", 1.0, SHINE_TIME)
