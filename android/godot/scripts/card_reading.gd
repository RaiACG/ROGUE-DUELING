class_name CardReading
extends SoftList
## What a card is and does, to read beside its picture: name, rarity and kind, its values as numbers to read at a glance,
## and its text. It scrolls when it is longer than its room.

const KIND_COLOR := Color(0.56, 0.82, 1.0)
const LINE_GAP := -2
const SEPARATION := 4
const VALUE_WIDTH := 3.0 # by the size of its letters
## Letters at the side of a duel, and on a sheet of its own, upright or wide: there a long text shrinks, down to
## the least, to stay in sight.
const SMALL := {"name": 17, "kind": 12, "caption": 10, "value": 21, "text": 13, "least": 13}
const MIDDLE := {"name": 19, "kind": 13, "caption": 11, "value": 23, "text": 15, "least": 12}
const LARGE := {"name": 25, "kind": 15, "caption": 13, "value": 30, "text": 16, "least": 13}

var _hud: Hud
var _letters: Dictionary
var _column := VBoxContainer.new()


func _init(hud: Hud, place: Rect2, letters: Dictionary) -> void:
	super(place)
	_hud = hud
	_letters = letters
	_column.custom_minimum_size.x = size.x
	_column.mouse_filter = MOUSE_FILTER_PASS
	_column.add_theme_constant_override("separation", SEPARATION)
	add_child(_column)


## `info`: as Hud.card_text() gives it.
func fill(info: Dictionary) -> void:
	for part in _column.get_children():
		_column.remove_child(part)
		part.queue_free()
	_add_words(info.name, _letters.name, Color.WHITE, -4).add_theme_font_override("font", _hud.headline)
	_add_kind(info)
	if info.atk != null:
		_add_values(info)
	var text: String = info.text.replace("\r", "").replace("\n\n", "\n")
	_add_words(text, _text_letters(info, text), Color(1, 1, 1, 0.92), LINE_GAP)


# The largest letters with which everything is in sight; when it has to scroll anyway, middling ones.
func _text_letters(info: Dictionary, text: String) -> int:
	var room := size.y - _height(info.name, _hud.headline, _letters.name) - _height(info.kind, Hud.FONT, _letters.kind) - SEPARATION * 3
	if info.atk != null:
		room -= Hud.FONT.get_height(_letters.value) + SEPARATION
	for letters in range(_letters.text, _letters.least - 1, -1):
		if _height(text, Hud.FONT, letters) <= room:
			return letters
	return (_letters.text + _letters.least) / 2


func _height(words: String, font: Font, letters: int) -> float:
	return font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, size.x, letters).y


# Its rarity in its colour, and what kind of card it is.
func _add_kind(info: Dictionary) -> void:
	var line := RichTextLabel.new()
	line.bbcode_enabled = true
	line.fit_content = true
	line.scroll_active = false
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override("normal_font_size", _letters.kind)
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
		var caption := _hud.text_label(value[0], _letters.caption, Hud.GOLD)
		caption.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(caption)
		var number := _hud.text_label(str(int(value[1])) if value[1] >= 0 else "?", _letters.value)
		number.custom_minimum_size.x = _letters.value * VALUE_WIDTH
		row.add_child(number)
	_column.add_child(row)
