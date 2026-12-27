class_name QuestionSheet
extends CutPanel
## A question in the middle of the display: the card it is about, what is asked, and the answers. A battle position is
## chosen from cards that lie as they would on the table.

signal answered(index: int)

const WIDTH := 460.0
const INSET := 16.0
const GAP := 10.0
const PICTURE := 76.0 # the width of the card that asks
const NAME_SIZE := 20
const ASKED_SIZE := 16
const ANSWER := 48.0
const ANSWER_SIZE := 16
## So many answers stand under each other; more of them in columns, and short ones in as many as this.
const MOST_ROWS := 4
const SHORT_ANSWER := 4 # letters
const SHORT_COLUMNS := 4
## The tile of a battle position.
const TILE := Vector2(166, 226)
const LEAST_TILE := 118.0
const CARD_SHARE := 0.8 # the longer side of its card, by the tile's width
const TILE_VALUE := 25
const TILE_LABEL := 12
const TILE_FOOT := 62.0
const RISE_TIME := 0.2
const FILL := Color(0.018, 0.026, 0.058, 0.97)

var _hud: Hud
var _area: Rect2


func _init(hud: Hud, area: Rect2) -> void:
	super(Color(Hud.BLUE, 0.95), 18.0)
	_hud = hud
	_area = area
	fill = FILL
	fill_end = FILL
	mouse_filter = MOUSE_FILTER_STOP


## Plain answers; `card`: {code, name} of the card or relic that asks, or {}.
func ask_answers(ask: Dictionary, card: Dictionary) -> void:
	size.x = minf(_area.size.x, WIDTH)
	var top := _add_head(ask.title, card)
	var options: Array = ask.options
	var columns := _columns(options)
	var rows := ceili(options.size() / float(columns))
	var room := Rect2(INSET, top, size.x - INSET * 2, rows * (ANSWER + GAP) - GAP)
	size.y = minf(room.end.y + INSET, _area.size.y)
	room.size.y = size.y - INSET - top
	var list := SoftList.new(room)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	list.add_child(grid)
	add_child(list)
	for i in options.size():
		var label: String = options[i].label
		var main := options.size() == 2 and i == 0
		var button := CutButton.new(label.to_upper(), Hud.GOLD if main else Strikes.color_named(label, Hud.BLUE))
		button.font_size = ANSWER_SIZE
		button.primary = main
		button.custom_minimum_size = Vector2((room.size.x + GAP) / columns - GAP, ANSWER)
		button.pressed.connect(answered.emit.bind(i))
		grid.add_child(button)
	_rise()


static func _columns(options: Array) -> int:
	if options.size() == 2:
		return 2
	if options.size() <= MOST_ROWS:
		return 1
	var short := options.all(func(option: Dictionary) -> bool: return option.label.length() <= SHORT_ANSWER)
	return SHORT_COLUMNS if short else 2


## Attack or Defense Position.
func ask_position(ask: Dictionary) -> void:
	var options: Array = ask.options
	var each := clampf((_area.size.x - INSET * 2 + GAP) / options.size() - GAP, LEAST_TILE, TILE.x)
	size.x = options.size() * (each + GAP) - GAP + INSET * 2
	var top := _add_head(ask.title, {})
	var tile := Vector2(each, each * CARD_SHARE + TILE_FOOT + GAP * 2)
	size.y = top + tile.y + INSET
	for i in options.size():
		_add_position(options[i], Rect2(Vector2(INSET + i * (each + GAP), top), tile), answered.emit.bind(i))
	_rise()


func _add_position(option: Dictionary, place: Rect2, chosen: Callable) -> void:
	var pos := int(option.pos)
	var defends := bool(pos & Places.DEFENSE)
	var color := Hud.BLUE if defends else Hud.GOLD
	var tile := CutButton.new("", color)
	tile.position = place.position
	tile.size = place.size
	tile.pressed.connect(chosen)
	add_child(tile)
	var long := place.size.x * CARD_SHARE
	var picture := _hud.card_picture(int(option.code) if pos & Places.FACE_UP else 0)
	picture.size = Vector2(long / RunCell.SHAPES.card, long)
	picture.position = Vector2(place.size.x / 2, GAP + long / 2) - picture.size / 2
	picture.pivot_offset = picture.size / 2
	picture.rotation = PI / 2 if defends else 0.0
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	tile.add_child(picture)
	var foot := place.size.y - TILE_FOOT
	var value := _add_line(tile, "", TILE_VALUE, Color.WHITE, Rect2(0, foot, place.size.x, 32))
	_add_line(tile, option.label.to_upper(), TILE_LABEL, color.lightened(0.35), Rect2(0, foot + 34, place.size.x, 18))
	var tell := func(_code := 0) -> void:
		var info := _hud.card_text(int(option.code))
		if info and info.get("def" if defends else "atk") != null:
			value.text = "%s %d" % ["DEF" if defends else "ATK", info.def if defends else info.atk]
	_hud.learned.connect(tell)
	tile.tree_exiting.connect(_hud.learned.disconnect.bind(tell))
	tell.call()


# The card that asks and the question beside it, or the question alone; returns where the answers begin.
func _add_head(title: String, card: Dictionary) -> float:
	var left := INSET
	var foot := INSET
	var beside: bool = card.has("code") or card.get("kind") == "relic"
	if beside:
		var picture := _picture_of(card)
		picture.position = Vector2.ONE * INSET
		add_child(picture)
		left += PICTURE + INSET
		foot += picture.size.y
	var width := size.x - left - INSET
	var top := INSET
	var named: String = card.get("name", "")
	if named:
		var heading := _add_words(named, NAME_SIZE, Color.WHITE, Rect2(left, top, width, 0), beside)
		heading.add_theme_font_override("font", _hud.headline)
		heading.size.y = _height(named, _hud.headline, NAME_SIZE, width)
		top += heading.size.y + GAP / 2
	var asked := _add_words(title, ASKED_SIZE, Color(1, 1, 1, 0.92), Rect2(left, top, width, 0), beside)
	asked.size.y = _height(title, Hud.FONT, ASKED_SIZE, width)
	return maxf(top + asked.size.y, foot) + INSET


func _picture_of(card: Dictionary) -> Control:
	if card.has("code"):
		return _hud.large_card(int(card.code), PICTURE)
	var picture := RunCell.make_picture(card, RunCell.RELIC, _hud)
	picture.size = Vector2(PICTURE, PICTURE * RunCell.SHAPES.relic)
	return picture


func _height(words: String, font: Font, letters: int, width: float) -> float:
	return font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width, letters).y


func _add_words(words: String, letters: int, color: Color, place: Rect2, beside: bool) -> Label:
	var label := _hud.text_label(words, letters, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.position = place.position
	label.size = place.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if beside else HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label


func _add_line(tile: Control, words: String, letters: int, color: Color, place: Rect2) -> Label:
	var label := _hud.text_label(words, letters, color)
	# Else it grows to the width its words would have in the usual letters.
	label.clip_text = true
	label.position = place.position
	label.size = place.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tile.add_child(label)
	return label


func _rise() -> void:
	pivot_offset = size / 2
	scale = Vector2.ONE * 0.92
	modulate.a = 0.0
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", Vector2.ONE, RISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, RISE_TIME * 0.6)
