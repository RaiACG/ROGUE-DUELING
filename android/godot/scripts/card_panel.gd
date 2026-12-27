class_name CardPanel
extends CutPanel
## The panel that says what a tapped card does, at the side of the duel: its picture, its values as numbers to read at a
## glance, and its text, which scrolls when it is longer than the panel.

const WIDTH := 244.0
## On an upright display it lies across: at most this wide, and this high.
const LYING := Vector2(480, 188)
const INSET := 12.0
const PICTURE := 146.0 # its width
const LYING_PICTURE := 112.0
const NAME_SIZE := 17
const KIND_SIZE := 12
const VALUE_SIZE := 21
const CAPTION_SIZE := 10
const TEXT_SIZE := 13
const LINE_GAP := -2
const KIND_COLOR := Color(0.56, 0.82, 1.0)

var _hud: Hud
var _column := VBoxContainer.new()


## `info`: as Hud.card_text() gives it.
func _init(hud: Hud, info: Dictionary, room: Vector2, lying: bool) -> void:
	super(Color(Hud.BLUE, 0.8), 14.0)
	_hud = hud
	size = room
	var width := LYING_PICTURE if lying else PICTURE
	var picture := hud.large_card(int(info.code), width)
	picture.position = Vector2(INSET, INSET) if lying else Vector2((size.x - width) / 2, INSET)
	add_child(picture)
	var corner := Vector2(width + INSET * 2, INSET) if lying else Vector2(INSET, picture.size.y + INSET * 2)
	var list := SoftList.new(Rect2(corner, size - corner - Vector2(INSET, INSET / 2)))
	add_child(list)
	_column.custom_minimum_size.x = list.size.x
	_column.mouse_filter = MOUSE_FILTER_PASS
	_column.add_theme_constant_override("separation", 4)
	list.add_child(_column)
	_fill(info)


func _fill(info: Dictionary) -> void:
	_add_words(info.name, NAME_SIZE, Color.WHITE, -4).add_theme_font_override("font", _hud.headline)
	_add_kind(info)
	if info.atk != null:
		_add_values(info)
	_add_words(info.text, TEXT_SIZE, Color(1, 1, 1, 0.92), LINE_GAP)


# Its rarity in its colour, and what kind of card it is.
func _add_kind(info: Dictionary) -> void:
	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("normal_font_size", KIND_SIZE)
	line.add_theme_color_override("default_color", KIND_COLOR)
	var rarity := Finish.rarity(int(info.code))
	var mark := "[color=#%s]%s[/color]   " % [CardFacts.COLORS[rarity].to_html(false), rarity] if rarity else ""
	line.text = mark + info.kind
	_column.add_child(line)


func _add_words(words: String, letters: int, color: Color, gap: int) -> Label:
	var label := _hud.text_label(words, letters, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", gap)
	label.custom_minimum_size.x = _column.custom_minimum_size.x
	_column.add_child(label)
	return label


# ATK and DEF; a Link monster has no DEF.
func _add_values(info: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	var values := [["ATK", info.atk]]
	if info.def != null:
		values.append(["DEF", info.def])
	for value: Array in values:
		var caption := _hud.text_label(value[0], CAPTION_SIZE, Hud.GOLD)
		caption.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(caption)
		var number := _hud.text_label(str(int(value[1])), VALUE_SIZE)
		number.custom_minimum_size.x = 62
		row.add_child(number)
	_column.add_child(row)
