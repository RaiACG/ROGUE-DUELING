class_name CardChoice
extends CutPanel
## All cards of one choice side by side: materials, Tributes, targets, or a card of the Deck. The chosen ones light up
## with their number. Above them stands what they are chosen for and what it needs. The sheet stays when the engine takes
## the cards one at a time and asks again after each ("live").

## Indices of the options, or null for none.
signal chosen(picks: Variant)
signal taken_back

const CORNER := 18.0
const GAP := 8.0
const INSET := 16.0
const CELL := Vector2(96, 140)
## A few cards are shown larger.
const LARGE_CELL := Vector2(128, 187)
## On a computer.
const DESKTOP_CELL := Vector2(176, 257)
const DESKTOP_WANTED := Vector2(104, 152)
const DESKTOP_TEXT := 15
## The least cards side by side.
const COLUMNS := 3
const WANTED := Vector2(66, 96)
const TITLE_HEIGHT := 40.0
## An upright display has the more room for the cards to choose from, up to so many side by side.
const UPRIGHT_COLUMNS := 4
const UPRIGHT_WANTED := Vector2(46, 67)
const UPRIGHT_TITLE := 32.0
const BUTTON := Vector2(132, 44)
## On the button that confirms, while the chosen cards do not suffice.
const MORE := "CHOOSE MORE"
const BADGE := 30.0
const EDGE := 4.0
const NAME_LETTERS := 20
const TEXT_LETTERS := 13
const LEAST_LETTERS := 14 # a long name shrinks to this before it is cut off
const FILL := Color(0.02, 0.03, 0.065, 0.97)
const WORDS := Color(1, 1, 1, 0.8)
const CHOSEN := Hud.GOLD
const UNCHOSEN := Color(0.72, 0.76, 0.86)
const CLOSED := Color(0.3, 0.32, 0.4)
const POP := 1.06
const POP_TIME := 0.16
const FAINT := 0.35

var _hud: Hud
var _ask: Dictionary
var _area: Rect2
var _picks: Array[int] = []
var _cells: Array[Control] = []
var _content: Control
var _confirm: CutButton


func _init(hud: Hud, ask: Dictionary, area: Rect2) -> void:
	super(Color(Hud.BLUE, 0.9), CORNER)
	_hud = hud
	_area = _beside_text(area)
	fill = FILL
	fill_end = FILL
	mouse_filter = MOUSE_FILTER_STOP
	_ask = ask
	_build()


## Builds the sheet again for a display of another shape; the chosen cards stay chosen.
func fit(area: Rect2) -> void:
	_area = _beside_text(area)
	_build()


# A tapped card's text (Hud.show_card) stands beside the sheet, or above it on an upright display, and the button of the
# Extra Deck keeps clear of the opponent's plate.
static func _beside_text(area: Rect2) -> Rect2:
	if area.size.y > area.size.x:
		return area.grow_side(SIDE_TOP, -CardSheet.TEXT_HEIGHT)
	if Hud.reads_outside(area):
		# Between the plates of the two duelists.
		return area.grow_individual(-Hud.PLATE.x - GAP, 0, -Hud.PLATE.x - GAP, 0)
	return area.grow_individual(-CardSheet.TEXT_WIDTH - GAP, -Hud.PLATE.y - Hud.EXTRA_HEIGHT - GAP, 0, 0)


## Whether a new question only goes on with the choice on this sheet.
func goes_on(ask: Dictionary) -> bool:
	return _is_live() and ask.get("live", false) and _wanted_code(ask) == _wanted_code(_ask) and _begins_alike(ask.options)


func go_on(ask: Dictionary) -> void:
	var grown: bool = ask.options.size() != _cells.size()
	_ask = ask
	if grown:
		_build()
	else:
		_refresh()


func _is_live() -> bool:
	return _ask.get("live", false)


static func _wanted_code(ask: Dictionary) -> int:
	return int(ask.get("card", {}).get("code", 0))


func _begins_alike(options: Array) -> bool:
	if options.size() < _cells.size():
		return false
	return range(_cells.size()).all(func(i: int) -> bool: return options[i].at == _ask.options[i].at)


func _build() -> void:
	if _content:
		_content.queue_free()
	_content = Control.new()
	_content.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_content)
	_cells.clear()
	var count: int = _ask.options.size()
	var room := _area.size.x - GAP * 2 - INSET * 2 + GAP
	var fits := func(size_of_card: Vector2) -> bool: return count * (size_of_card.x + GAP) <= room
	var cell := LARGE_CELL if fits.call(LARGE_CELL) else CELL
	if Desktop.is_on():
		cell = DESKTOP_CELL if fits.call(DESKTOP_CELL) else LARGE_CELL
	var columns := clampi(int(room / (cell.x + GAP)), COLUMNS, maxi(count, COLUMNS))
	var upright := _hud.safe.size.x < _hud.safe.size.y
	var wanted := UPRIGHT_WANTED if upright else WANTED
	if Desktop.is_on():
		wanted = DESKTOP_WANTED
	var title_height := UPRIGHT_TITLE if upright else TITLE_HEIGHT
	if upright:
		columns = clampi(count, COLUMNS, UPRIGHT_COLUMNS)
	# On a narrow display the cards are a little smaller.
	cell *= minf(1.0, (room / columns - GAP) / cell.x)
	var rows := ceili(count / float(columns))
	var area := _area
	if rows == 1 and Hud.reads_outside(_hud.safe):
		area.size.y -= _hud.hand_room() # the player's hand stays in sight
	var top := GAP + (wanted.y + GAP if _ask.has("card") else 0.0) + title_height
	var foot := BUTTON.y + GAP * 2.5
	# A whole row is always in sight.
	cell *= minf(1.0, (area.size.y - GAP * 3 - top - foot) / cell.y)
	# Room for the words above and the buttons below, however few cards there are.
	size.x = clampf(columns * (cell.x + GAP) - GAP + INSET * 2, minf(BUTTON.x * 3, _area.size.x), _area.size.x)
	size.y = minf(top + rows * (cell.y + GAP) + foot, area.size.y - GAP * 2)
	if _ask.has("card"):
		_add_wanted(_ask.card, wanted)
	_add_title(Rect2(INSET, top - title_height, size.x - INSET * 2, title_height))
	_add_cards(Rect2(INSET, top, size.x - INSET * 2, size.y - top - foot), mini(columns, count), cell)
	_add_buttons(size.y - BUTTON.y - GAP * 1.5)
	position = area.get_center() - size / 2
	_refresh()


# The card the choice is for, and what it needs. A relic only borrows the picture of its card.
func _add_wanted(card: Dictionary, room: Vector2) -> void:
	var relic := _hud.relic(card.get("relic") if card.get("relic") else "")
	var words := relic if relic else card
	# A relic that acts by itself hangs on no card.
	var code := int(card.code) if card.code else int(relic.get("art", 0))
	var picture := _hud.card_picture(code)
	picture.position = Vector2(INSET, GAP * 1.5)
	picture.size = room
	_hud.on_tap(picture, _hud.show_card.bind(code))
	_content.add_child(picture)
	var left := INSET + room.x + GAP * 1.5
	var width := size.x - left - INSET
	var wide := _hud.headline.get_string_size(words.name, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_LETTERS).x
	var title := _hud.text_label(words.name, maxi(int(NAME_LETTERS * minf(width / wide, 1.0)), LEAST_LETTERS))
	title.add_theme_font_override("font", _hud.headline)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.position = Vector2(left, GAP)
	title.size = Vector2(width, NAME_LETTERS * 1.4)
	_content.add_child(title)
	var top := title.position.y + title.size.y + GAP / 2
	_content.add_child(_hud.long_text(words.text, DESKTOP_TEXT if Desktop.is_on() else TEXT_LETTERS, WORDS, Rect2(left, top, width, GAP * 1.5 + room.y - top)))


func _add_title(place: Rect2) -> void:
	var label := _hud.text_label(_ask.title, 16, Hud.GOLD.lightened(0.35))
	label.position = place.position
	label.size = place.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(label)


func _add_cards(place: Rect2, columns: int, cell: Vector2) -> void:
	var scroll := SoftList.new(place)
	_content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", int(GAP))
	grid.add_theme_constant_override("v_separation", int(GAP))
	scroll.add_child(grid)
	for i in _ask.options.size():
		_cells.append(_card(i, cell))
		grid.add_child(_cells[i])


func _card(index: int, room: Vector2) -> Control:
	var option: Dictionary = _ask.options[index]
	var holder := Control.new()
	holder.custom_minimum_size = room
	holder.mouse_filter = MOUSE_FILTER_PASS
	_hud.on_tap(holder, _tap.bind(index))
	var picture := _hud.card_picture(int(option.code))
	picture.name = "Picture"
	picture.size = room
	picture.pivot_offset = room / 2
	if option.has("at"):
		_hud.add_origin(picture, option.at, room)
	holder.add_child(picture)
	Hover.lift(holder, picture)
	var mark := Control.new()
	mark.name = "Mark"
	mark.mouse_filter = MOUSE_FILTER_IGNORE
	picture.add_child(mark)
	var edge := ReferenceRect.new()
	edge.editor_only = false
	edge.border_color = CHOSEN
	edge.border_width = EDGE
	edge.size = room
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	mark.add_child(edge)
	var badge := ColorRect.new()
	badge.color = CHOSEN
	badge.size = Vector2(BADGE, BADGE)
	badge.position.x = room.x - BADGE
	badge.mouse_filter = MOUSE_FILTER_IGNORE
	mark.add_child(badge)
	var number := _hud.text_label("", 19, Color.BLACK)
	number.name = "Number"
	number.add_theme_constant_override("outline_size", 0)
	number.position = badge.position
	number.size = badge.size
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(number)
	return holder


func _add_buttons(top: float) -> void:
	_confirm = CutButton.new(Hud.CONFIRM, Hud.GOLD)
	_confirm.pressed.connect(_finish)
	var buttons := [_confirm]
	if _ask.get("undo"):
		buttons.append(_button("CANCEL", taken_back.emit))
	elif _ask.cancel and not _ask.get("finish"):
		buttons.append(_button("CANCEL", chosen.emit.bind(null)))
	var width := buttons.size() * (BUTTON.x + GAP) - GAP
	for i in buttons.size():
		buttons[i].size = BUTTON
		buttons[i].position = Vector2(size.x / 2 - width / 2 + i * (BUTTON.x + GAP), top)
		_content.add_child(buttons[i])


func _button(title: String, action: Callable) -> CutButton:
	var button := CutButton.new(title, Hud.BLUE)
	button.pressed.connect(action)
	return button


func _tap(index: int) -> void:
	var option: Dictionary = _ask.options[index]
	if int(option.code):
		_hud.show_card(int(option.code))
	if option.get("off"):
		return
	if _is_live():
		chosen.emit([index])
		return
	if index in _picks:
		_picks.erase(index)
	else:
		if _picks.size() >= int(_ask.max):
			_picks.pop_front()
		_picks.append(index)
	_refresh()


func _finish() -> void:
	if not _is_ready():
		return
	chosen.emit(null if _is_live() else _picks.duplicate())


func _is_ready() -> bool:
	if _is_live():
		return _ask.get("finish", false)
	return MaterialSum.fits(_ask, _picks) if _ask.has("sum") else _picks.size() >= int(_ask.min)


# The number of a card among the chosen ones, from 1, or 0.
func _number_of(index: int) -> int:
	return int(_ask.options[index].get("on", 0)) if _is_live() else _picks.find(index) + 1


func _refresh() -> void:
	var count := 0
	for i in _cells.size():
		var number := _number_of(i)
		count += int(number > 0)
		var picture: Control = _cells[i].get_node("Picture")
		var mark: Control = picture.get_node("Mark")
		if number and not mark.visible:
			_pop(picture)
		mark.visible = number > 0
		mark.get_node("Number").text = str(number)
		picture.self_modulate = Color.WHITE if number else CLOSED if _ask.options[i].get("off") else UNCHOSEN
	if not count and Desktop.is_on():
		for i in _cells.size():
			if not _ask.options[i].get("off"):
				_cells[i].get_node("Picture").self_modulate = Color.WHITE
	var ready := _is_ready()
	_confirm.modulate.a = 1.0 if ready else FAINT
	_confirm.primary = ready
	if _ask.has("sum") and not ready:
		_confirm.text = MaterialSum.progress(_ask, _picks)
	elif count and not ready:
		_confirm.text = MORE
	else:
		_confirm.text = "%s  %d" % [Hud.CONFIRM, count] if count else Hud.CONFIRM


func _pop(picture: Control) -> void:
	if not is_inside_tree():
		return
	picture.scale = Vector2.ONE * POP
	create_tween().tween_property(picture, "scale", Vector2.ONE, POP_TIME).set_ease(Tween.EASE_OUT)
