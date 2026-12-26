class_name NamePlate
extends Control
## The name of a summoned ace in letters of polished metal on dark glass (name_plate.gdshader); below it, in one row, its
## level and its strength, which counts up. All of it shines in the colour of the monster's attribute.

const GLASS := preload("res://shaders/name_plate.gdshader")
const METAL := preload("res://shaders/polished.gdshader")
const SIZES := Vector2(26, 50) # of the name's letters, the smallest and the largest
const SHARE := 13.0 # of the display's width for a letter of the name
const FILL := 0.84 # the most of the display's width that the name takes
## Heights, by the size of the name's letters.
const NAME_ROW := 1.18
const FACTS_ROW := 0.68
const MARGIN := 0.12
const FACT_SCALE := 0.56 # of the numbers' letters
const CAPTION_SCALE := 0.36 # of ATK and DEF
const STAR_SCALE := 0.46
const GAP := 0.6 # between the facts
const CAPTION_GAP := 0.18 # between a caption and its number
const OUTLINE := 0.16
const INK := Color(0.01, 0.012, 0.03, 0.95)
const XYZ := 0x800000
const LINK := 0x4000000
const NAME_DELAY := 0.08
const NAME_SLIDE := 1.6 # how far the name comes, by the size of its letters
const FACTS_DELAY := 0.26
const APPEAR := 0.24
const COUNT_TIME := 0.42

var _headline: Font
var _tint := Color.WHITE
var _letters := 0.0
var _looks: Array[ShaderMaterial] = []


func _init(headline: Font, color: Color) -> void:
	_headline = headline
	_tint = color
	mouse_filter = MOUSE_FILTER_IGNORE


## Lays it out for a display `width` wide; its size is known afterwards.
func fill(event: Dictionary, width: float) -> void:
	_letters = clampf(width / SHARE, SIZES.x, SIZES.y)
	var wide := _headline.get_string_size(event.name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_letters)).x
	_letters *= minf(1.0, width * FILL / wide)
	size = Vector2(width, _letters * (NAME_ROW + FACTS_ROW + MARGIN * 2))
	_add_glass()
	_add_name(event.name, -1.0 if int(event.at.p) == 0 else 1.0)
	_add_facts(event)


## The age of the scene, from 0 to 1.
func set_age(age: float) -> void:
	for look in _looks:
		look.set_shader_parameter("age", age)


func _add_glass() -> void:
	var glass := ColorRect.new()
	glass.size = size
	glass.mouse_filter = MOUSE_FILTER_IGNORE
	glass.material = _look(GLASS, size)
	add_child(glass)


# It glides in from the duelist's side.
func _add_name(text: String, side: float) -> void:
	var label := _text(text, _headline, _letters)
	label.size = Vector2(size.x, _letters * NAME_ROW)
	label.position.y = _letters * MARGIN
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.material = _look(METAL, label.size)
	add_child(label)
	label.position.x = side * _letters * NAME_SLIDE
	label.modulate.a = 0.0
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "modulate:a", 1.0, APPEAR).set_delay(NAME_DELAY)
	tween.tween_property(label, "position:x", 0.0, APPEAR * 2).set_delay(NAME_DELAY) \
			.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


# Level, ATK and DEF side by side, in the middle of their row.
func _add_facts(event: Dictionary) -> void:
	var type := int(event.type)
	var level := int(event.level)
	var facts: Array[Control] = []
	if level > 0 and not type & LINK:
		var stars := LevelStars.new(level, _letters * STAR_SCALE, bool(type & XYZ))
		stars.play(FACTS_DELAY)
		facts.append(stars)
	facts.append(_fact("ATK", event.attack))
	facts.append(_fact("LINK", level) if type & LINK else _fact("DEF", event.get("defense", 0)))
	var gap := _letters * GAP
	var row := Control.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(row)
	var left := 0.0
	for fact in facts:
		fact.position = Vector2(left, -fact.size.y / 2)
		left += fact.size.x + gap
		row.add_child(fact)
	var wide := left - gap
	# Many stars on a narrow display: the whole row is drawn smaller.
	row.scale = Vector2.ONE * minf(1.0, size.x * FILL / wide)
	row.position = Vector2((size.x - wide * row.scale.x) / 2, _letters * (MARGIN + NAME_ROW + FACTS_ROW / 2))


# A small caption in the attribute's colour and its number, on one line.
func _fact(caption: String, value: float) -> Control:
	var number := _text(_written(value), LifePlate.NUMBERS, _letters * FACT_SCALE)
	var title := _text(caption, LifePlate.NUMBERS, _letters * CAPTION_SCALE)
	title.add_theme_color_override("font_color", _tint.lerp(Color.WHITE, 0.35))
	# Labels know their own size only once they are shown.
	var digits := _room_of(number)
	number.position.x = _room_of(title).x + _letters * CAPTION_GAP
	title.position.y = _line_of(number) - _line_of(title)
	var fact := Control.new()
	fact.mouse_filter = MOUSE_FILTER_IGNORE
	fact.size = Vector2(number.position.x + digits.x, digits.y)
	fact.add_child(title)
	fact.add_child(number)
	fact.modulate.a = 0.0
	var tween := fact.create_tween().set_parallel()
	tween.tween_property(fact, "modulate:a", 1.0, APPEAR).set_delay(FACTS_DELAY)
	if value > 0:
		tween.tween_method(func(share: float) -> void: number.text = _written(value * share), 0.0, 1.0, COUNT_TIME) \
				.set_delay(FACTS_DELAY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return fact


static func _room_of(label: Label) -> Vector2:
	var font: Font = label.get_theme_font("font")
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size"))


# Where the letters of a label stand.
static func _line_of(label: Label) -> float:
	return label.get_theme_font("font").get_ascent(label.get_theme_font_size("font_size"))


# The engine writes a strength that depends on something else as a negative number.
static func _written(value: float) -> String:
	return "?" if value < 0 else str(roundi(value))


func _text(text: String, font: Font, letters: float) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", int(letters))
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", int(letters * OUTLINE))
	return label


func _look(shader: Shader, room: Vector2) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = shader
	look.set_shader_parameter("tint", _tint)
	look.set_shader_parameter("size", room)
	_looks.append(look)
	return look
