class_name NameTitle
extends Control
## The title of a summoned ace, set straight into its scene: what it is, its name in capitals of polished metal, a fine
## stroke of light, and its level and strength. It hangs on the duelist's side of the display, away from the monster.

const METAL := preload("res://shaders/polished.gdshader")
const KINDS := {
	Bursts.FUSION: "FUSION", Bursts.RITUAL: "RITUAL", Bursts.SYNCHRO: "SYNCHRO", Bursts.XYZ: "XYZ", Bursts.LINK: "LINK",
	Bursts.PENDULUM: "PENDULUM",
}
## The largest letters of the name beside the monster and below it, and in how many lines it may stand there.
const BESIDE := [54.0, 3]
const BELOW := [36.0, 2]
const SMALLEST := 20.0
const FACTS_FOLLOW := 0.8 # what stands around a long name shrinks no further than to this share of its usual size
const UNBROKEN := "\u00a0" # the space in "Number 39" and before a dash
const STEP := 2.0 # by which the letters shrink until the name fits
const LINE := 1.06 # by the size of the name's letters
## Sizes and distances of all else, by `_unit`: the size of the name's letters, or a little more under a long name.
const KIND_SCALE := 0.34
const KIND_ROW := 0.62
const KIND_SPACING := 0.16 # between its letters, by their own size
const STROKE_ROW := 0.5
const STROKE := 0.045
const STARS_ROW := 0.72
const STAR_SCALE := 0.46
const FACTS_ROW := 0.8
const FACT_SCALE := 0.72
const CAPTION_SCALE := 0.34
const CAPTION_GAP := 0.16
const FACT_GAP := 0.6
const SHADOW := 0.05
const INK := Color(0.01, 0.01, 0.03, 0.85)
## Its parts follow one another.
const DELAY := 0.1
const BETWEEN := 0.055
const APPEAR := 0.3
const SLIDE := 0.9
const COUNT_TIME := 0.45
## Letters and figures that nearly every title has, for warm_up().
const SAMPLE := {
	"name": "The Quick Brown Fox Jumps Over Lazy Dog", "attribute": 0, "type": Bursts.SYNCHRO, "level": 8,
	"attack": 1234567890, "defense": 0,
}
const SAMPLE_WIDTH := 350.0
const UNSEEN := 0.002
const WARM_TIME := 1.2 # until its last part has come

var _tint := Color.WHITE
var _font: Font = Hud.grand_font()
var _letters := 0.0
var _unit := 0.0
var _to_right := false
var _down := 0.0
var _parts := 0
var _metal: Array[ShaderMaterial] = []


## Sets a title once, too small and dark to see, so that its letters and its metal are ready for the first ace.
static func warm_up(parent: Control) -> void:
	var title := NameTitle.new(Color.BLACK, false)
	title.scale = Vector2.ONE * UNSEEN
	parent.add_child(title)
	title.fill(SAMPLE, SAMPLE_WIDTH, BESIDE)
	title.create_tween().tween_callback(title.queue_free).set_delay(WARM_TIME)


## `to_right`: it hangs on the right side, as the opponent's does.
func _init(color: Color, to_right: bool) -> void:
	_tint = color
	_to_right = to_right
	mouse_filter = MOUSE_FILTER_IGNORE


## Lays it out in a column `width` wide, `form` is BESIDE or BELOW; its size is known afterwards.
func fill(event: Dictionary, width: float, form: Array) -> void:
	size.x = width
	var bound := RegEx.create_from_string(" (?=\\d|- )")
	var lines := _broken(bound.sub(String(event.name).to_upper(), UNBROKEN, true), width, form)
	_unit = maxf(_letters, form[0] * FACTS_FOLLOW)
	_add(_kind_of(event), KIND_ROW)
	for line in lines:
		var label := _text(line.replace(UNBROKEN, " "), _font, _letters)
		label.material = metal(_tint, _room_of(label))
		_metal.append(label.material)
		_add(label, LINE * _letters / _unit)
	_add(_stroke(), STROKE_ROW)
	var type := int(event.type)
	if int(event.level) > 0 and not type & Bursts.LINK:
		_add(_stars(int(event.level), bool(type & Bursts.XYZ)), STARS_ROW)
	_add(_facts(event), FACTS_ROW)
	size.y = _down


## The age of the scene, from 0 to 1.
func set_age(age: float) -> void:
	for look in _metal:
		look.set_shader_parameter("age", age)


# The name in as few lines as its largest letters allow; sets the size of the letters.
func _broken(text: String, width: float, form: Array) -> PackedStringArray:
	_letters = form[0]
	while true:
		var lines := _wrapped(text, width)
		var fits := lines.size() <= int(form[1])
		for line in lines:
			fits = fits and _wide(line) <= width
		if fits or _letters <= SMALLEST:
			return lines
		_letters -= STEP
	return []


func _wrapped(text: String, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for word in text.split(" "):
		if lines and _wide(lines[-1] + " " + word) <= width:
			lines[-1] += " " + word
		else:
			lines.append(word)
	return lines


func _wide(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_letters)).x


# Puts a part under the ones before it; it glides in from the display's edge a little after them.
func _add(part: Control, row: float) -> void:
	var room := part.size
	if part is Label:
		room = _room_of(part)
	var place := Vector2(size.x - room.x if _to_right else 0.0, _down + (row * _unit - room.y) / 2)
	add_child(part)
	_down += row * _unit
	part.position = place + Vector2((SLIDE if _to_right else -SLIDE) * _unit, 0)
	part.modulate.a = 0.0
	var tween := part.create_tween().set_parallel()
	var delay := DELAY + BETWEEN * _parts
	tween.tween_property(part, "modulate:a", 1.0, APPEAR * 0.6).set_delay(delay)
	tween.tween_property(part, "position:x", place.x, APPEAR).set_delay(delay) \
			.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_parts += 1


# Its attribute and its kind in small, wide-set capitals.
func _kind_of(event: Dictionary) -> Label:
	var words: String = Strikes.NAMES[Strikes.attribute_of(int(event.attribute))].to_upper()
	var kind := SummonGate.kind_of(int(event.type))
	if KINDS.has(kind):
		words += "  /  " + KINDS[kind]
	var spaced := FontVariation.new()
	spaced.base_font = LifePlate.NUMBERS
	spaced.spacing_glyph = int(_unit * KIND_SCALE * KIND_SPACING)
	var label := _text(words, spaced, _unit * KIND_SCALE)
	label.add_theme_color_override("font_color", _pale())
	return label


# It is brightest at the display's edge and runs out toward the monster.
func _stroke() -> TextureRect:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([_pale(), Color(_tint, 0.7), Color(_tint, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var light := GradientTexture2D.new()
	light.gradient = fade
	light.height = 1
	var stroke := TextureRect.new()
	stroke.texture = light
	stroke.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stroke.flip_h = _to_right
	stroke.mouse_filter = MOUSE_FILTER_IGNORE
	stroke.size = Vector2(size.x, maxf(2.0, _unit * STROKE))
	return stroke


func _stars(level: int, rank: bool) -> LevelStars:
	var stars := LevelStars.new(level, minf(_unit * STAR_SCALE, size.x / (level * (1.0 + LevelStars.GAP))), rank)
	stars.play(DELAY + BETWEEN * _parts)
	return stars


func _facts(event: Dictionary) -> Control:
	var link := bool(int(event.type) & Bursts.LINK)
	var row := Control.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	_add_fact(row, "ATK", event.attack)
	row.size.x += _unit * FACT_GAP
	if link:
		_add_fact(row, "LINK", event.level)
	else:
		_add_fact(row, "DEF", event.get("defense", 0))
	return row


# A small caption in the attribute's colour and its number, which counts up, at the end of the row.
func _add_fact(row: Control, caption: String, value: float) -> void:
	var title := _text(caption, LifePlate.NUMBERS, _unit * CAPTION_SCALE)
	var number := _text(_written(value), LifePlate.NUMBERS, _unit * FACT_SCALE)
	title.add_theme_color_override("font_color", _pale())
	var digits := _room_of(number)
	title.position = Vector2(row.size.x, _line_of(number) - _line_of(title))
	number.position.x = row.size.x + _room_of(title).x + _unit * CAPTION_GAP
	row.add_child(title)
	row.add_child(number)
	row.size = Vector2(number.position.x + digits.x, digits.y)
	if value > 0:
		number.create_tween().tween_method(
				func(share: float) -> void: number.text = _written(value * share), 0.0, 1.0, COUNT_TIME) \
				.set_delay(DELAY + BETWEEN * _parts).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _pale() -> Color:
	return _tint.lerp(Color.WHITE, 0.4)


# Labels know their own size only once they are shown.
static func _room_of(label: Label) -> Vector2:
	var font := label.get_theme_font("font")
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
	label.add_theme_color_override("font_shadow_color", INK)
	var drop := maxi(1, int(letters * SHADOW))
	label.add_theme_constant_override("shadow_offset_x", drop)
	label.add_theme_constant_override("shadow_offset_y", drop)
	label.add_theme_constant_override("shadow_outline_size", drop * 2)
	return label


## The polished metal of a label that fills `room`.
static func metal(tint: Color, room: Vector2) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = METAL
	look.set_shader_parameter("tint", tint)
	look.set_shader_parameter("size", room)
	return look
