class_name RunScreen
extends Control
## A screen of the roguelike, drawn from the host's message (android/web/src/duel-link/campaign-screens.js): the run's
## numbers at the top, sections of items to scroll through and the buttons at the foot. Tapping an item opens a closer
## look (run_sheet.gd) unless it is a plain choice. The page "deck" lets the player move cards in and out of the deck.

signal asked(action: String, value: Variant)
signal tapped
signal heard(sound: String, pitch: float, volume: float)

## Letters of a button: the largest, the least, and what turns its width by letter into a size.
const BUTTON_LETTERS := 19.0
const LEAST_BUTTON_LETTERS := 11.0
const LETTERS_ACROSS := 1.75
const PRICE_MARK := "  ·  " # between what a button does and what it costs
const GAP := Hud.MARGIN
const HEAD := Vector2(56, 50)
const CHIP := Vector2(96, 44)
const COIN := 17.0 # beside the number of coins
const COIN_GAP := 4.0
const CHIP_GAP := 6.0
const FOOT_BUTTON := 54.0
const FOOT_WIDTH := 210.0
## Buttons may be this narrow when that puts all of them in one row, which leaves the list more room.
const FOOT_LEAST := 160.0
## And this narrow on an upright display, side by side above the main button.
const FOOT_LEAST_TALL := 96.0
## A line of the note with some air: a Label leaves out a line it has not quite the height for.
const NOTE_LINE := 26.0
## About how many points a letter of the note takes.
const NOTE_LETTER := 7.8
const HEADING_HEIGHT := 28.0
const LINE_HEIGHT := 26.0
const TOTAL_LETTERS := 24
const COUNT_TIME := 1.4
const SEARCH_HEIGHT := 42.0
const HERO_SHARE := 0.36
## About how wide an item is, by kind, in an ordinary and in a "big" section.
const PLAIN_KINDS := ["word", "figure", "slot"] # there is no more to see of these
const WIDTHS := {"card": 88.0, "relic": 104.0, "pack": 92.0, "person": 142.0, "word": 150.0, "figure": 150.0, "slot": 88.0}
const BIG_WIDTHS := {"card": 150.0, "relic": 150.0, "pack": 130.0, "person": 168.0, "word": 180.0}
## Items are this much larger on a wide display.
const WIDE_SCALE := 1.35
## At most so many relics beside another section say what they do.
const TOLD_RELICS := 4
# Relics may be this narrow when that puts all of them side by side.
const RELIC_LEAST := 80.0
## A search shows this many items; typing narrows it down.
const SEARCH_LIMIT := 60
const MORE_BUTTON := Vector2(190, 32)
## A section counts as in sight once this much of it shows.
const SECTION_PEEK := 70.0
const SHARED_GAP := 28.0 # between two sections in one row
const SCROLL_TIME := 0.35
const POP_CELLS := 20
const POP_STEP := 0.022
## A section marked `slim` leaves the room to what follows it.
const SLIM := 0.6
## How far large items shrink and grow, as shares of the width they would like.
const LEAST_BIG := 0.6
const MOST_BIG := 1.5
const LEAST_ROW := 0.7 # of a duelist, to stand in one row with the others
## A page that is a little too tall draws its items this much smaller, if that puts all of them in sight.
const SHRINK := [1.0, 0.93, 0.86, 0.8, 0.74]
## The list sinks into the dark where it goes on below the display.
const FADE_HEIGHT := 76.0
const FADE := Color(0.008, 0.012, 0.03, 0.96)

## The light of a victory: its middle, as a share of the display, and its strength.
const GLORY_HEART := Vector2(0.5, -0.12)
const GLORY := 0.6
const EMBERS := preload("res://shaders/embers.gdshader")
const LINES_WIDTH := 460.0 # of a table of numbers
const MOST_SCANS := 40 # that a page shows without regard to how far they are from the display
const RELICS := "RELICS" # the host's button that shows the relics of the run

var _hud: Hud
var _screen: Dictionary
var _area: Rect2
var _color: Color
var _scroll: SoftList
var _content: Control
var _more: CutButton
var _fade: TextureRect
var _shrink := 1.0
var _big_room := 0.0 # the height left for a section of large items
# Where each titled section starts in the list: [title, top].
var _marks: Array = []
var _search := ""
# The items around the display, on a page that lists very many.
var _near := []
var _field: TextField
var _animated := true


func _init(hud: Hud, screen: Dictionary, area: Rect2, scrolled := 0, animated := true) -> void:
	_hud = hud
	_screen = screen
	_area = area
	# The cards of a booster come out of it, and those of a won duel are dealt.
	if not animated:
		screen.erase("deal")
	_animated = animated and not (screen.has("pack") or screen.has("deal"))
	_color = Hud.RED if screen.get("danger") else Hud.GOLD if screen.get("won") else Hud.BLUE
	mouse_filter = MOUSE_FILTER_IGNORE
	if screen.get("won"):
		_add_mood(PackOpening.LIGHT, {"heart": GLORY_HEART, "tint": Hud.GOLD, "power": GLORY})
	elif screen.get("lost"):
		_add_mood(EMBERS, {"tint": Hud.RED})
	_build_head()
	var top := HEAD.y + GAP * 2
	# On a narrow display the run's numbers stand below the title.
	if _is_narrow():
		top += _build_chips(HEAD.y + GAP * 2, area.size.x)
	var body := Rect2(area.position + Vector2(0, top), area.size - Vector2(0, top))
	body.size.y -= _build_foot()
	if screen.get("hero"):
		body = _build_hero(body)
	if screen.get("note"):
		var height := NOTE_LINE * ceilf(screen.note.length() * NOTE_LETTER / body.size.x)
		var note := _line(self, screen.note, 15, Rect2(body.position, Vector2(body.size.x, height)), Color(1, 1, 1, 0.8))
		note.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_constant_override("line_spacing", -2)
		body = body.grow_side(SIDE_TOP, -height - 6)
	if screen.get("search") or screen.get("find"):
		_build_search(Rect2(body.position, Vector2(body.size.x, SEARCH_HEIGHT)))
		body = body.grow_side(SIDE_TOP, -SEARCH_HEIGHT - GAP)
	_build_scroll(body)
	_fill()
	if screen.has("pack"):
		_open_pack(screen.pack)
	elif screen.has("deal"):
		_open_pack("")
	if screen.has("gained"):
		_show_gained()
	if scrolled:
		_scroll.ready.connect(func() -> void: _scroll.set_deferred("scroll_vertical", scrolled))


## How far the list is scrolled, for the same page shown again.
func scrolled() -> int:
	return _scroll.scroll_vertical


# Covers the page with the booster its cards come from. The rest of the page appears once they lie there. Without a
# `picture` they are dealt onto the open page. A page built again, for another display, has its cards on it at once.
func _open_pack(picture: String) -> void:
	var cells: Array[RunCell] = []
	for cell in _content.get_children():
		if cell is RunCell and cell.position.y + cell.size.y <= _scroll.size.y:
			cells.append(cell)
	var parts := get_children().filter(func(part: Node) -> bool: return picture and part != _scroll)
	for part: Control in parts:
		part.modulate.a = 0.0
	var opening := PackOpening.new(_hud, picture, cells, _area)
	opening.heard.connect(heard.emit)
	opening.finished.connect(func() -> void:
		_screen.erase("pack")
		_screen.erase("deal")
		_scroll.let_out(false)
		for part: Control in parts:
			part.create_tween().tween_property(part, "modulate:a", 1.0, PackOpening.LEAVE_TIME))
	_scroll.let_out(true)
	add_child(opening.backdrop)
	move_child(opening.backdrop, 0)
	add_child(opening)


# The relics the player has just gained fly to the button that shows them all, or to the page's foot.
func _show_gained() -> void:
	var goal := Vector2(_area.get_center().x, _area.end.y)
	for button in get_children():
		if button is CutButton and button.text == RELICS:
			goal = button.position + button.size / 2
	var gain := RelicGain.new(_hud, _screen.gained, _area, goal)
	gain.heard.connect(heard.emit)
	_screen.erase("gained")
	add_child(gain)


# --- the frame around the list ---


# What fills the whole display behind the page: golden rays from above after a victory, embers after a lost run.
func _add_mood(shader: Shader, look: Dictionary) -> void:
	var mood := ColorRect.new()
	# To the display's very edges, beyond the area the page keeps to.
	mood.size = _hud.display_size()
	mood.mouse_filter = MOUSE_FILTER_IGNORE
	mood.material = ShaderMaterial.new()
	mood.material.shader = shader
	mood.material.set_shader_parameter("size", mood.size)
	for setting: String in look:
		mood.material.set_shader_parameter(setting, look[setting])
	add_child(mood)


func _build_head() -> void:
	var back := IconButton.new("back", Hud.GOLD)
	back.position = _area.position + Vector2(0, 2)
	back.size = HEAD
	back.visible = _screen.has("back")
	back.pressed.connect(func() -> void: _send(_screen.back))
	add_child(back)
	var left := HEAD.x + GAP * 1.6 if back.visible else 4.0
	var chips_width := 0.0
	if not _is_narrow():
		chips_width = _screen.get("stats", []).size() * (CHIP.x + 6)
		_build_chips(4, chips_width)
	var room := _area.size.x - left - chips_width
	var letters := minf(room / (_screen.title.length() * Screens.LETTER), Screens.HEAD_LETTERS)
	var title := _line(self, _screen.title, int(letters), Rect2(_area.position + Vector2(left, 0), Vector2(room, HEAD.y + 4)))
	title.add_theme_font_override("font", _hud.headline)
	title.add_theme_color_override("font_color", _color.lightened(0.7))
	for part: Array in [[_area.size.x, Color(1, 1, 1, 0.14)], [minf(_area.size.x * 0.3, 220.0), _color]]:
		var line := ColorRect.new()
		line.color = part[1]
		line.position = _area.position + Vector2(0, HEAD.y + GAP)
		line.size = Vector2(part[0], 1.5)
		add_child(line)


func _is_narrow() -> bool:
	return _area.size.x < Hud.NARROW


# The run's numbers in a row that ends at the right; returns the height they take.
func _build_chips(top: float, width: float) -> float:
	var chips: Array = _screen.get("stats", [])
	for i in chips.size():
		var each := (width + CHIP_GAP) / chips.size()
		_build_chip(chips[i], Rect2(_area.end.x - width + i * each, _area.position.y + top, each - CHIP_GAP, CHIP.y))
	return CHIP.y + GAP if chips else 0.0


# A number of the run: [label, value].
func _build_chip(chip: Array, place: Rect2) -> void:
	var pane := CutPanel.new(Color(Hud.GOLD if chip[0] == "COINS" else Hud.BLUE, 0.7), 8.0)
	pane.position = place.position
	pane.size = place.size
	add_child(pane)
	var value: String = chip[1] if chip[1] is String else str(int(chip[1]))
	for line: Array in [[chip[0], 10, 2.0, 14.0, Color(1, 1, 1, 0.6)], [value, 18, 15.0, 27.0, Color.WHITE]]:
		var label := _line(pane, line[0], line[1], Rect2(2, line[2], pane.size.x - 4, line[3]), line[4])
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if chip[0] == "COINS" and line[0] == value:
			_add_coin(pane, label)


# A coin before the number of coins; the two stand in the middle together.
func _add_coin(pane: Control, number: Label) -> void:
	var letters := number.get_theme_font_size("font_size")
	var words := number.get_theme_font("font").get_string_size(number.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters)
	var wide := words.x + COIN + COIN_GAP
	number.position.x += (COIN + COIN_GAP) / 2
	var at := Vector2((pane.size.x - wide) / 2, number.position.y + (number.size.y - COIN) / 2)
	pane.add_child(Badges.icon(Badges.COIN, Rect2(at, Vector2.ONE * COIN)))


func _foot_columns(buttons: Array) -> int:
	var columns := mini(buttons.size(), maxi(int(_area.size.x / FOOT_WIDTH), 2))
	if _foot_width(buttons.size()) >= FOOT_LEAST:
		return buttons.size()
	var others := buttons.size() - 1
	if others > columns and buttons[-1].get("primary") and _foot_width(others) >= FOOT_LEAST_TALL:
		return others
	return columns


# How wide each button is with so many in a row.
func _foot_width(columns: int) -> float:
	return (_area.size.x + GAP) / columns - GAP


# The buttons at the foot, as many in a row as fit; returns the height they take.
func _build_foot() -> float:
	var buttons: Array = _screen.get("buttons", [])
	if buttons.is_empty():
		return 0.0
	var columns := _foot_columns(buttons)
	var rows := ceili(buttons.size() / float(columns))
	var height := rows * (FOOT_BUTTON + GAP)
	var width := minf(_foot_width(columns), FOOT_WIDTH * 1.5)
	for i in buttons.size():
		var column := i % columns
		var in_row := mini(columns, buttons.size() - (i - column))
		# The last row fills the width, so that the main button is easy to hit.
		var each := width if in_row == columns else minf(_foot_width(in_row), FOOT_WIDTH * 1.5)
		var left := (_area.size.x - in_row * each - (in_row - 1) * GAP) / 2 + column * (each + GAP)
		var place := Rect2(_area.position.x + left, _area.end.y - height + GAP + floori(i / float(columns)) * (FOOT_BUTTON + GAP), each, FOOT_BUTTON)
		var row := buttons.slice(i - column, i - column + columns)
		add_child(make_button(buttons[i], _color, place, _press.bind(buttons[i]), letters_for(row, each)))
	return height


## The size of the letters that suits every button of one row, `width` wide each. A main button has its own.
static func letters_for(row: Array, width: float) -> int:
	var lengths := row.map(func(what: Dictionary) -> int: return 1 if what.get("primary") else _parts(what)[0].length())
	var longest: int = lengths.max()
	return int(clampf(width * LETTERS_ACROSS / longest, LEAST_BUTTON_LETTERS, BUTTON_LETTERS))


# What a button does, and what it costs, which stands above in small letters. A main button has all in one line.
static func _parts(what: Dictionary) -> PackedStringArray:
	return PackedStringArray([what.label]) if what.get("primary") else what.label.split(PRICE_MARK, false, 1)


## A button of the host: {label, primary, disabled}; `letters` is what its row shares (letters_for).
static func make_button(what: Dictionary, color: Color, place: Rect2, action: Callable, letters := 0) -> CutButton:
	var parts := _parts(what)
	var made := CutButton.new(parts[0].to_upper(), Hud.GOLD if what.get("primary") else color)
	if parts.size() > 1:
		made.caption = parts[1].to_upper()
		made.caption_color = Hud.GOLD
	made.position = place.position
	made.size = place.size
	made.primary = what.get("primary", false)
	var own := int(minf(BUTTON_LETTERS, place.size.x * LETTERS_ACROSS / parts[0].length()))
	made.font_size = letters if letters and not made.primary else own
	if what.get("disabled"):
		made.primary = false
		made.modulate = Color(1, 1, 1, 0.4)
		made.mouse_filter = MOUSE_FILTER_IGNORE
	else:
		made.pressed.connect(action)
	return made


func _press(what: Dictionary) -> void:
	if what.get("confirm"):
		_open_sheet({"kind": "word", "name": "ARE YOU SURE?", "text": what.confirm, "verb": what.label, "send": what.send})
	elif what.get("typed"):
		_send([what.send[0], _field.text])
	else:
		_send(what.send)


# The duelist the page is about: beside the list, or above it on a tall display. Returns the room left.
func _build_hero(body: Rect2) -> Rect2:
	var tall := _area.size.y > _area.size.x
	var place := Rect2(body.position, body.size * (Vector2(1, HERO_SHARE) if tall else Vector2(HERO_SHARE, 1)))
	var picture := RunCell.make_picture(_screen.hero, _color, _hud)
	picture.position = place.position
	picture.size = place.size
	# A wide band would cut the head off.
	if OwnLook.is_own(_screen.hero.get("picture", "")) and not tall:
		OwnLook.fill(picture, _screen.hero.picture)
	else:
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(picture)
	var text: String = _screen.hero.get("text", "") if _screen.hero.get("text") else ""
	var foot := _line(self, text, 15, Rect2(place.position + Vector2(8, place.size.y - 30), Vector2(place.size.x - 16, 26)))
	foot.add_theme_constant_override("outline_size", 8)
	foot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	if tall:
		return body.grow_side(SIDE_TOP, -place.size.y - GAP)
	return body.grow_side(SIDE_LEFT, -place.size.x - GAP * 1.5)


func _build_search(place: Rect2) -> void:
	var field := TextField.new("Search", place)
	if _screen.get("find"):
		# The host searches, among more cards than the page holds.
		field.placeholder_text = _screen.get("hint", "Type a card's name")
		field.text = _screen.get("text", "")
		field.text_submitted.connect(func(text: String) -> void: asked.emit(_screen.find, text))
	else:
		field.text_changed.connect(func(text: String) -> void:
			_search = text.to_lower()
			_animated = false
			_fill())
	add_child(field)
	_field = field


func _build_scroll(place: Rect2) -> void:
	_scroll = SoftList.new(place)
	add_child(_scroll)
	_fade = _make_fade(place.end.y)
	add_child(_fade)
	# The buttons at the foot stand on it.
	move_child(_scroll, 0)
	move_child(_fade, 1)
	_more = CutButton.new("", Hud.GOLD)
	_more.size = MORE_BUTTON
	_more.position = Vector2(place.get_center().x - MORE_BUTTON.x / 2, place.end.y - MORE_BUTTON.y)
	_more.font_size = 15
	_more.pressed.connect(_show_more)
	add_child(_more)
	_scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void:
		_point_below()
		_show_near())


# Dark from the list's end down to the edge of the display, so that no line shows where the list stops.
func _make_fade(end: float) -> TextureRect:
	var top := end - FADE_HEIGHT
	var height := _area.end.y + FADE_HEIGHT - top
	var shades := GradientTexture2D.new()
	shades.fill_to = Vector2(0, 1)
	shades.gradient = Gradient.new()
	shades.gradient.offsets = PackedFloat32Array([0.0, FADE_HEIGHT / height])
	shades.gradient.colors = PackedColorArray([Color(FADE, 0.0), FADE])
	var fade := TextureRect.new()
	fade.texture = shades
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	fade.position = Vector2(-_area.end.x, top)
	fade.size = Vector2(_area.end.x * 3, height)
	return fade


# The next section out of sight, or null.
func _next_mark() -> Variant:
	var end := _scroll.scroll_vertical + _scroll.size.y - SECTION_PEEK
	var hidden := _marks.filter(func(mark: Array) -> bool: return mark[1] > end)
	return hidden[0] if hidden else null


# Names what waits below the end of the screen, so that nobody misses it.
func _point_below() -> void:
	var next: Variant = _next_mark()
	_more.visible = _content.custom_minimum_size.y > _scroll.scroll_vertical + _scroll.size.y + SECTION_PEEK
	_more.text = "▼  " + (str(next[0]).get_slice("  ·  ", 0).to_upper() if next else "MORE")
	_more.queue_redraw()
	_fade.visible = _more.visible


func _show_more() -> void:
	var next: Variant = _next_mark()
	var target: float = next[1] if next else _scroll.scroll_vertical + _scroll.size.y * 0.8
	create_tween().tween_property(_scroll, "scroll_vertical", int(target), SCROLL_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# --- the list ---


func _fill() -> void:
	if _content:
		_content.queue_free()
	_content = Control.new()
	_content.mouse_filter = MOUSE_FILTER_PASS
	_scroll.add_child(_content)
	var sections: Array = _deck_sections() if _screen.page == "deck" else _screen.sections
	if _search:
		sections = sections.filter(func(section: Dictionary) -> bool: return not _items_of(section, _scroll.size.x).is_empty())
	var top := 0.0
	var row_top := 0.0
	var shown := 0
	_marks.clear()
	_big_room = _scroll.size.y
	for section: Dictionary in sections:
		if not section.get("big"):
			_big_room -= _height_of(section, _scroll.size.x)
	_shrink = _fitting_shrink(sections)
	for i in sections.size():
		var section: Dictionary = sections[i]
		var place := Rect2(0, top, _scroll.size.x, 0)
		var second: bool = _shares_row(sections, i)
		if second or _shares_row(sections, i + 1):
			place.size.x = (_scroll.size.x - SHARED_GAP) / 2
		if second:
			place.position = Vector2(place.size.x + SHARED_GAP, row_top)
		row_top = place.position.y
		top = maxf(top, _add_section(section, place, shown))
		shown += section.get("items", []).size()
	_content.custom_minimum_size = Vector2(_scroll.size.x, top)
	_point_below()
	_near.clear()
	_show_near()


# Hundreds of scans would fill the phone's memory until it closes the app. So a page lets go of those of the page before,
# and on a long one only the items around the display have theirs.
func _show_near() -> void:
	var top := _scroll.scroll_vertical - _scroll.size.y
	var end := _scroll.scroll_vertical + _scroll.size.y * 2
	var cells := _content.get_children().filter(func(cell: Node) -> bool: return cell is RunCell and cell.scan())
	var near := cells
	if cells.size() > MOST_SCANS:
		near = cells.filter(func(cell: RunCell) -> bool: return cell.position.y < end and cell.position.y + cell.size.y > top)
	if near == _near and near:
		return
	_near = near
	_hud.art.preload_cards(near.map(func(cell: RunCell) -> int: return cell.scan()))
	for cell: RunCell in cells:
		cell.show_picture(cell in near)


# The share of their usual size at which all items are in sight, or 1 when even the smallest are too tall.
func _fitting_shrink(sections: Array) -> float:
	if sections.any(func(section: Dictionary) -> bool: return section.has("tasks")):
		return 1.0
	for share: float in SHRINK:
		_shrink = share
		var top := 0.0
		var row_top := 0.0
		for i in sections.size():
			var second := _shares_row(sections, i)
			var wide: float = (_scroll.size.x - SHARED_GAP) / 2 if second or _shares_row(sections, i + 1) else _scroll.size.x
			row_top = row_top if second else top
			top = maxf(top, row_top + _height_of(sections[i], wide))
		if top - GAP * 2 <= _scroll.size.y:
			return share
	return 1.0


func _height_of(section: Dictionary, wide: float) -> float:
	var height := HEADING_HEIGHT + 4 if section.get("title") else 0.0
	height += section.get("lines", []).size() * LINE_HEIGHT
	var items := _items_of(section, wide)
	if items:
		var grid := _grid_of(section, items, wide)
		height += ceili(items.size() / float(grid.columns)) * grid.row_height
	return height + GAP


# On a wide display a section marked `beside` stands next to the one before it.
func _shares_row(sections: Array, index: int) -> bool:
	return index > 0 and index < sections.size() and not _is_narrow() and sections[index].get("beside", false)


# Lists a section in `place`, whose height is open; returns where the next section starts.
func _add_section(section: Dictionary, place: Rect2, before: int) -> float:
	if section.has("lines"):
		var wide := minf(place.size.x, LINES_WIDTH)
		place = Rect2(place.position + Vector2((place.size.x - wide) / 2, 0), Vector2(wide, 0))
	var left := place.position.x
	var top := place.position.y
	if section.get("title"):
		_marks.append([section.title, top])
		var heading := _line(_content, section.title, 17, Rect2(left + 2, top, place.size.x - 4, HEADING_HEIGHT), _color.lightened(0.6))
		heading.add_theme_font_override("font", _hud.headline)
		if section.has("total"):
			_add_total(int(section.total), Rect2(left, top, place.size.x, HEADING_HEIGHT))
		top += HEADING_HEIGHT + 4
	for line: Array in section.get("lines", []):
		_line(_content, line[0], 15, Rect2(left + 4, top, place.size.x * 0.75, LINE_HEIGHT), Color(1, 1, 1, 0.8))
		var value := _line(_content, line[1], 15, Rect2(left + 4, top, place.size.x - 8, LINE_HEIGHT), Hud.GOLD)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top += LINE_HEIGHT
	for task: Dictionary in section.get("tasks", []):
		var row := TaskRow.new(_hud, task, place.size.x, _color)
		row.position = Vector2(left, top)
		_content.add_child(row)
		top += row.size.y + 6
	return _add_cells(section, Rect2(left, top, place.size.x, 0), before) + GAP


# The sum of a list's numbers at the end of its heading, above a fine line; it counts up while a victory's cards are dealt.
func _add_total(total: int, place: Rect2) -> void:
	var sum := _line(_content, "+%d" % total, TOTAL_LETTERS, Rect2(place.position, place.size - Vector2(4, 0)), Hud.GOLD.lightened(0.2))
	sum.add_theme_font_override("font", _hud.headline)
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var line := ColorRect.new()
	line.color = Color(Hud.GOLD, 0.35)
	line.position = place.position + Vector2(0, place.size.y + 1)
	line.size = Vector2(place.size.x, 1)
	_content.add_child(line)
	if _screen.has("deal"):
		var count := sum.create_tween()
		count.tween_method(func(share: float) -> void: sum.text = "+%d" % roundi(total * share), 0.0, 1.0, COUNT_TIME) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


# A section's items as this page shows them: found by the search, and relics that say what they do where there is room.
func _items_of(section: Dictionary, wide: float) -> Array:
	var items: Array = section.get("items", [])
	if _search:
		items = items.filter(func(item: Dictionary) -> bool: return _search in str(item.get("name", "")).to_lower())
	if _screen.get("search") and not _screen.get("all"):
		items = items.slice(0, SEARCH_LIMIT)
	var told := ""
	if items and items[0].kind == "relic":
		var halved := wide < _scroll.size.x
		if section.get("big"):
			told = RunCell.TOLD_BESIDE if _is_narrow() else RunCell.TOLD_BELOW
		elif halved and items.size() <= TOLD_RELICS:
			told = RunCell.TOLD_BESIDE
	if told:
		return items.map(func(item: Dictionary) -> Dictionary: return item.merged({"told": told}))
	return items


# How items stand in rows: how many side by side, how wide each and how far apart the rows.
func _grid_of(section: Dictionary, items: Array, wide: float) -> Dictionary:
	var wish: float = (BIG_WIDTHS if section.get("big") else WIDTHS)[items[0].kind] * (1.0 if _is_narrow() else WIDE_SCALE)
	wish *= _shrink * (SLIM if section.get("slim") else 1.0)
	if items[0].get("told") == RunCell.TOLD_BESIDE:
		wish = wide
	var columns := maxi(int((wide + GAP) / (wish + GAP)), 1 if wish >= wide else 2)
	if items[0].kind == "relic" and not items[0].has("told") and (wide + GAP) / items.size() - GAP >= RELIC_LEAST:
		columns = maxi(columns, items.size())
	var fitting := (wide + GAP) / columns - GAP
	var tallest := func(width: float) -> float:
		return items.map(func(item: Dictionary) -> float: return RunCell.height_of(item, width)).max()
	if section.get("big"):
		var best := _one_row(items, wide, wish)
		if not best:
			best = _largest_fit(items.size(), wide, wish, tallest)
		if best:
			columns = best.columns
			fitting = best.width
	var row_height: float = tallest.call(fitting) + GAP
	if columns == 1:
		# Rows of one are as high as each needs: on average this much.
		row_height = items.reduce(func(sum: float, item: Dictionary) -> float: return sum + RunCell.height_of(item, fitting), 0.0) \
				/ items.size() + GAP
	return {"columns": columns, "width": fitting, "row_height": row_height}


# Duelists stand in one row, where they grow tall, as long as each has the room it wishes for; otherwise empty.
func _one_row(items: Array, wide: float, wish: float) -> Dictionary:
	var width := minf((wide + GAP) / items.size() - GAP, wish * MOST_BIG)
	if items[0].kind != "person" or _is_narrow() or width < wish * LEAST_ROW:
		return {}
	return {"columns": items.size(), "width": width}


# The columns that let large items be the largest with all of them in sight, beside the page's other sections; empty when
# they would become too small.
func _largest_fit(count: int, wide: float, wish: float, tallest: Callable) -> Dictionary:
	var best := {}
	var least := wish * LEAST_BIG
	for columns in range(1, count + 1):
		var rows := ceili(count / float(columns))
		var width := minf((wide + GAP) / columns - GAP, wish * MOST_BIG)
		while width >= least and rows * (tallest.call(width) + GAP) > _big_room:
			width -= 4
		if width >= least and width > best.get("width", 0.0):
			best = {"columns": columns, "width": width}
	return best


# Puts the section's items in rows, in the middle when they do not fill one; returns where the next section starts.
func _add_cells(section: Dictionary, place: Rect2, before: int) -> float:
	var top := place.position.y
	var wide := place.size.x
	var items := _items_of(section, wide)
	if items.is_empty():
		return top
	var grid := _grid_of(section, items, wide)
	var columns: int = grid.columns
	var fitting: float = grid.width
	var row_height: float = grid.row_height
	if items[0].get("told") == RunCell.TOLD_BELOW:
		var foot: float = items.map(func(item: Dictionary) -> float: return RunCell.foot_of(item, fitting)).max()
		items = items.map(func(item: Dictionary) -> Dictionary: return item.merged({"foot": foot}))
	if section.get("big") and items[0].kind == "person" and items.size() == columns:
		# One row of duelists stands tall and in the middle of the room it has.
		var foot: float = items.map(func(item: Dictionary) -> float: return RunCell.foot_of(item, fitting)).max()
		var shape := clampf((_big_room - foot - GAP) / fitting, RunCell.SHAPES.person, RunCell.TALLEST_PERSON)
		items = items.map(func(item: Dictionary) -> Dictionary: return item.merged({"shape": shape}))
		row_height = fitting * shape + foot + GAP
		top += maxf(0.0, (_big_room - row_height) / 2)
	var passed := 0.0
	for i in items.size():
		var row := floori(i / float(columns))
		var in_row := mini(columns, items.size() - row * columns) if section.get("big") else columns
		var left := (wide - in_row * (fitting + GAP) + GAP) / 2
		var cell := RunCell.new(_hud, items[i], fitting, _color)
		cell.position = Vector2(place.position.x + left + (i % columns) * (fitting + GAP), top + (passed if columns == 1 else row * row_height))
		passed += cell.size.y + GAP
		cell.tapped.connect(_on_cell.bind(items[i]))
		if items[i].kind not in PLAIN_KINDS:
			cell.held.connect(_open_sheet.bind(items[i]))
		_content.add_child(cell)
		if _animated:
			_pop_in(cell, before + i)
	return top + ceili(items.size() / float(columns)) * row_height


func _pop_in(cell: Control, order: int) -> void:
	if order >= POP_CELLS:
		return
	var light := cell.modulate
	cell.pivot_offset = cell.size / 2
	cell.scale = Vector2.ONE * 0.75
	cell.modulate = Color(light, 0)
	var tween := cell.create_tween().set_parallel()
	tween.tween_property(cell, "scale", Vector2.ONE, 0.3).set_delay(order * POP_STEP) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(cell, "modulate", light, 0.2).set_delay(order * POP_STEP)


# The deck and the rest of the collection, copies of a card side by side; a tap moves a card over.
func _deck_sections() -> Array:
	var selected: Array = _screen.selected
	var main := []
	var extra := []
	var rest := []
	for card: Dictionary in _screen.pool:
		var item := {"kind": "card", "id": card.id, "send": ["toggle", card.at], "fresh": card.fresh}
		if card.at not in selected:
			rest.append(item)
		elif card.extra:
			extra.append(item)
		else:
			main.append(item)
	for list: Array in [main, extra, rest]:
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.id < b.id)
	return [
		{"title": "MAIN DECK  ·  %d  (%d to %d)" % [main.size(), _screen.min, _screen.max], "items": main},
		{"title": "EXTRA DECK  ·  %d" % extra.size() if extra else "", "items": extra},
		{"title": "COLLECTION  ·  %d  ·  tap to add, hold to read" % rest.size(), "items": rest},
	]


func _on_cell(item: Dictionary) -> void:
	tapped.emit()
	if item.get("send") and not item.has("verb") and not item.get("locked"):
		asked.emit(item.send[0], item.send[1] if item.send.size() > 1 else null)
	elif item.kind not in PLAIN_KINDS:
		_open_sheet(item)


func _send(send: Array) -> void:
	tapped.emit()
	asked.emit(send[0], send[1] if send.size() > 1 else null)


func _open_sheet(item: Dictionary) -> void:
	var sheet := RunSheet.new(_hud, item, _area, _color)
	sheet.sent.connect(_send)
	add_child(sheet)


func _line(on: Node, text: String, letters: int, place: Rect2, color := Color.WHITE) -> Label:
	var label := _hud.text_label(text, letters, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.position = place.position
	label.size = place.size
	on.add_child(label)
	return label
