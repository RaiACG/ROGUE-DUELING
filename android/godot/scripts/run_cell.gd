class_name RunCell
extends Control
## One item of a roguelike screen: a card, a relic, a pack, a duelist or a word to choose, with its price and its marks.
## Items are listed in android/web/src/duel-link/campaign-items.js.

signal tapped
signal held

const FRAMED := preload("res://shaders/framed.gdshader")
const STAGE := preload("res://shaders/stage.gdshader")
const HOLD_TIME := 0.4
const RELIC_FOOT := 48.0 # two lines of its name
const CORNER := 10.0
const PACK_MARGIN := 9
const RIM := 1.5
const PICTURE_INSET := Vector2(3, RIM) # inside the frame, whose left side is a bar
const TALL_FOOT := 64.0
const PRICE_HEIGHT := 24.0
const RELIC := Color(0.72, 0.5, 1.0)
## The light a duelist stands in, by their picture.
const LIGHTS := [
	Color(0.24, 0.56, 1.0), Color(0.56, 0.34, 1.0), Color(1.0, 0.26, 0.34), Color(0.12, 0.78, 0.8), Color(1.0, 0.6, 0.2),
]
const DARK := Color(0.02, 0.03, 0.06, 0.82)
const FADED := Color(0.42, 0.45, 0.55)
## A locked duelist stands in the dark; how to unlock them stays bright.
const SHADOWED := Color(0.3, 0.32, 0.42)
## Height for a width, by kind.
const SHAPES := {"card": 1185.0 / 813.0, "slot": 1185.0 / 813.0, "pack": 1.68, "relic": 0.97, "person": 1.12}
## A duelist's picture may be this much taller than wide where there is room (item.shape).
const TALLEST_PERSON := 2.1
## The kinds without a picture have a height of their own.
const FLAT_HEIGHTS := {"word": 54.0, "figure": 78.0}
const SLOT_LIGHT := 0.35 # of the outline of an empty place
## What a relic does may be read on it (item.told): TOLD_BELOW its name, or TOLD_BESIDE its picture in a low row.
const TOLD_BELOW := "below"
const TOLD_BESIDE := "beside"
const TOLD_COLOR := Color(1, 1, 1, 0.8)
const TOLD_LETTERS := 13
const TOLD_LETTER := 7.1 # about the width of one, and of the gap that words leave at the end of a line
const TOLD_LINE := 17.0
const TOLD_NAME := 30.0
const TOLD_MOST := 6 # lines below a picture; the closer look has the rest
const BESIDE_PICTURE := 96.0 # its width, and the least height of the row
const BESIDE_NAME := 32.0
const BESIDE_MOST := 3 # lines: rows are alike, and calm
const BESIDE_PRICE := Vector2(86, 24)
const ROOM_FOR_TWO_LINES := 30.0
const LEAST_LETTERS := 10
const TAG_LETTERS := 11

var item: Dictionary
var _hud: Hud
var _color: Color
var _stage: TextureRect
var _card: TextureRect
var _press := 0


func _init(hud: Hud, what: Dictionary, width: float, color: Color) -> void:
	_hud = hud
	item = what
	_color = RELIC if item.kind == "relic" else color
	custom_minimum_size = Vector2(width, height_of(item, width))
	size = custom_minimum_size
	mouse_filter = MOUSE_FILTER_PASS
	hud.on_tap(self, func() -> void:
		if _press >= 0:
			tapped.emit())
	_build()
	if (item.get("locked") and not item.has("unlock")) or item.get("sold"):
		modulate = FADED
	Hover.lift(self, self)


static func height_of(what: Dictionary, width: float) -> float:
	if FLAT_HEIGHTS.has(what.kind):
		return FLAT_HEIGHTS[what.kind]
	var price := PRICE_HEIGHT + 4 if what.has("price") else 0.0
	if what.get("told") == TOLD_BESIDE:
		return maxf(BESIDE_PICTURE, BESIDE_NAME + 10 + what.get("lines", BESIDE_MOST) * TOLD_LINE)
	return width * what.get("shape", SHAPES[what.kind]) + foot_of(what, width) + price


# How many lines its text takes in this width.
static func _lines_of(what: Dictionary, width: float, letter: float) -> int:
	var lines := 0
	for part: String in str(what.text).split("\n"):
		lines += ceili(part.length() * letter / width)
	return lines


# The width of the words beside a picture.
static func _beside_room(width: float) -> float:
	return width - BESIDE_PICTURE - 26


## A row that tells all of what the item does, in up to `most` lines.
static func telling_all(what: Dictionary, width: float, most: int) -> Dictionary:
	var lines := _lines_of(what, _beside_room(width), TOLD_LETTER)
	return what.merged({"told": TOLD_BESIDE, "lines": clampi(lines, BESIDE_MOST, most)})


# As many whole sentences of a text as fit into that many lines, or the beginning of its first; the closer look has all.
static func _brief(text: String, width: float, lines: int) -> String:
	var room := int(width / TOLD_LETTER * lines)
	text = text.replace("\n", " ")
	if text.length() <= room:
		return text
	var end := text.rfind(". ", room - 1)
	if end > 0:
		return text.left(end + 1) + " …"
	return text.left(text.rfind(" ", room - 1)).rstrip(",;:") + "…"


## The room below the picture: for the name, and for what is told about it. `foot` sets it for a whole row.
static func foot_of(what: Dictionary, width: float) -> float:
	if what.get("told") == TOLD_BELOW:
		return what.get("foot", TOLD_NAME + mini(_lines_of(what, width - 20, TOLD_LETTER), TOLD_MOST) * TOLD_LINE + 12)
	return {"card": 0.0, "slot": 0.0, "relic": RELIC_FOOT, "pack": RELIC_FOOT}.get(what.kind, TALL_FOOT)


func _build() -> void:
	match item.kind:
		"word":
			_build_word()
			return
		"figure":
			_build_figure()
			return
		"slot":
			_build_slot()
			return
		"card":
			var picture := _hud.card_picture(int(item.id), item.get("small", false))
			picture.size = Vector2(size.x, size.x * SHAPES.card)
			add_child(picture)
			_card = picture
			if item.get("small") or item.get("badge"):
				# Master Duel's rarity.
				var rarity := Finish.rarity(int(item.id))
				if rarity:
					_add_mark(rarity, CardFacts.COLORS[rarity], picture.size.y)
		_:
			if item.get("told") == TOLD_BESIDE:
				_build_beside()
			else:
				_build_pane()
	if item.has("price"):
		_add_price()
	var count := int(item.get("owned", 0))
	if count:
		_add_mark("×%d" % count, _color)
	elif item.get("fresh"):
		_add_mark("NEW", Hud.GOLD)
	elif item.get("held"):
		_add_mark("HELD", Hud.GOLD)
	elif item.get("locked"):
		_add_mark("LOCKED", Color(0.7, 0.75, 0.85))


func _build_word() -> void:
	var chosen: bool = item.get("chosen", false)
	var pane := _pane(Hud.GOLD if chosen else _color, size)
	if chosen:
		pane.fill_end = Hud.GOLD.darkened(0.68)
	var small: String = item.get("text", "")
	_add_line(item.name, 15, Rect2(8, 4 if small else 0, size.x - 16, 28 if small else int(size.y)))
	if small:
		_add_line(small, 11, Rect2(8, 28, size.x - 16, 20), Color(1, 1, 1, 0.65))


# A number, large, over what it counts.
func _build_figure() -> void:
	_pane(_color, size)
	var value := _add_line(item.value, 30, Rect2(8, 3, size.x - 16, 50), Hud.GOLD.lightened(0.25))
	value.add_theme_font_override("font", _hud.headline)
	_add_line(item.name, 12, Rect2(8, size.y - 27, size.x - 16, 18), Color(1, 1, 1, 0.72))


# The outline of a card with a plus: here one can still be chosen.
func _build_slot() -> void:
	var outline := _pane(_color, size)
	outline.modulate.a = SLOT_LIGHT
	_add_line("+", 30, Rect2(Vector2.ZERO, size), Color(_color.lightened(0.4), 0.7))


func _pane(color: Color, room: Vector2) -> CutPanel:
	var pane := CutPanel.new(Color(color, 0.85), CORNER)
	pane.size = room
	pane.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pane)
	return pane


# A low row: the picture at the left, the name and what it does beside it, the price at the end of the name.
func _build_beside() -> void:
	_pane(_color, size)
	_add_stage(Vector2(BESIDE_PICTURE, size.y - RIM * 2), size)
	var left := BESIDE_PICTURE + PICTURE_INSET.x + 10
	var wide := _beside_room(size.x)
	var named := wide - (BESIDE_PRICE.x + 4 if item.has("price") else 0.0)
	var title := _add_line(item.name, 16, Rect2(left, 6, named, BESIDE_NAME - 8))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_add_told(Rect2(left, BESIDE_NAME + 4, wide, size.y - BESIDE_NAME - 6), item.get("lines", BESIDE_MOST))


func _add_stage(room: Vector2, pane: Vector2) -> void:
	var stage := make_picture(item, _color, _hud)
	stage.position = PICTURE_INSET
	stage.size = room
	CutPanel.frame(stage.material, stage.position, pane, CORNER)
	for layer: Control in stage.get_children():
		if layer.material:
			CutPanel.frame(layer.material, stage.position, pane, CORNER)
	add_child(stage)
	_stage = stage


func _add_told(place: Rect2, lines: int) -> void:
	var label := _add_line(_brief(str(item.text), place.size.x, lines), TOLD_LETTERS, place, TOLD_COLOR)
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	if item.told == TOLD_BESIDE:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


# The picture above, the name on a band below it.
func _build_pane() -> void:
	var picture_height: float = size.x * item.get("shape", SHAPES[item.kind])
	var foot := foot_of(item, size.x)
	var room := Vector2(size.x, picture_height + foot)
	_pane(_color, room)
	_add_stage(Vector2(size.x - PICTURE_INSET.x - RIM, picture_height), room)
	if item.has("told"):
		_add_line(item.name, 17, Rect2(6, picture_height + 4, size.x - 12, TOLD_NAME - 4))
		_add_told(Rect2(10, picture_height + TOLD_NAME + 4, size.x - 20, foot - TOLD_NAME - 8), TOLD_MOST)
		return
	if item.has("unlock"):
		_stage.modulate = SHADOWED
		_add_progress(picture_height)
	var tags: Array = item.get("tags", [])
	# What relics and packs do is for the closer look; their names have both lines.
	var text := "" if item.kind in ["relic", "pack"] else str(item.get("text", ""))
	var line: String = _joined(tags, size.x - 12) if tags else text
	if item.has("unlock"):
		line = item.unlock.text
	var top := picture_height + 3
	var name_height := foot - 5 if line.is_empty() else 24.0
	_add_line(item.name, 14, Rect2(6, top, size.x - 12, name_height))
	if line:
		_add_line(line, TAG_LETTERS, Rect2(6, top + 25, size.x - 12, foot - 30),
				Color(Hud.GOLD if tags or item.has("unlock") else Color.WHITE, 0.85))
	if item.get("curses"):
		var warn := CutPanel.new(Hud.RED, 6.0)
		warn.fill = Hud.RED.darkened(0.7)
		warn.position = Vector2(6, picture_height - 24)
		warn.size = Vector2(size.x - 12, 22)
		warn.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(warn)
		_add_line(" · ".join(item.curses.map(func(curse: Dictionary) -> String: return curse.name)), 11,
				Rect2(warn.position + Vector2(4, 0), warn.size - Vector2(8, 0)), Color(1, 0.8, 0.8))


# Two tags have a line each where both fit; otherwise all follow each other.
func _joined(tags: Array, width: float) -> String:
	var font := _hud.look.default_font
	var fits := func(tag: String) -> bool:
		return font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_LETTERS).x <= width
	return ("\n" if tags.size() == 2 and tags.all(fits) else " · ").join(tags)


# How far the player is with a locked duelist's task, where it takes more than one step.
func _add_progress(foot: float) -> void:
	if int(item.unlock.target) > 1:
		_add_mark("%d / %d" % [item.unlock.value, item.unlock.target], Hud.GOLD, foot)


## The card whose large scan this shows, itself or as a relic's artwork; 0 for none.
func scan() -> int:
	if _card and not item.get("small"):
		return int(item.id)
	return int(item.get("art", 0)) if _stage else 0


## Shows that scan, or lets go of it while the item is far from the display.
func show_picture(on: bool) -> void:
	if not scan():
		return
	var picture := _card if _card else _stage
	if not on:
		picture.remove_from_group(Hud.PICTURES)
		picture.texture = _hud.art.back if _card else null
	elif _card:
		_hud.show_scan(_card, scan())
		_hud.art.hurry(scan())
	else:
		_hud.show_artwork(_stage, scan())


## The item's picture on a lit stage, where a duelist without a background stands in the light. A relic shows a card's
## artwork (`art`).
static func make_picture(what: Dictionary, color: Color, hud: Hud) -> TextureRect:
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	picture.clip_contents = true
	picture.material = ShaderMaterial.new()
	picture.material.shader = FRAMED
	var backdrop := ColorRect.new()
	backdrop.show_behind_parent = true
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	backdrop.set_anchors_preset(PRESET_FULL_RECT)
	var look := ShaderMaterial.new()
	look.shader = STAGE
	var alone: bool = what.has("picture") and what.get("kind", "person") == "person"
	var light: Color = LIGHTS[hash(what.picture) % LIGHTS.size()] if alone else color
	look.set_shader_parameter("tint", light)
	look.set_shader_parameter("phase", float(hash(what.name) % 100) if what.has("name") else 0.0)
	backdrop.material = look
	picture.add_child(backdrop)
	if what.kind == "pack":
		# A booster stands on the stage; every one takes the same room, whatever its scan's shape.
		var pack := TextureRect.new()
		pack.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pack.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pack.mouse_filter = MOUSE_FILTER_IGNORE
		pack.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, PACK_MARGIN)
		picture.add_child(pack)
		PictureBook.fetch(what.picture, pack.set_texture)
	elif alone and not OwnLook.is_own(what.picture):
		picture.add_child(Figure.new(what.picture, light))
	elif what.has("art"):
		hud.show_artwork(picture, int(what.art))
	else:
		PictureBook.fetch(what.get("picture", ""), picture.set_texture)
	return picture


func _add_price() -> void:
	var place := Rect2(0, size.y - PRICE_HEIGHT, size.x, PRICE_HEIGHT)
	if item.get("told") == TOLD_BESIDE:
		place = Rect2(Vector2(size.x - BESIDE_PRICE.x - 8, 6), BESIDE_PRICE)
	var pill := CutPanel.new(Color(Hud.RED if item.get("dear") and not item.get("sold") else Hud.GOLD, 0.9), 7.0)
	pill.position = place.position
	pill.size = place.size
	pill.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pill)
	_add_line(item.price, 13, place, Hud.RED.lightened(0.4) if item.get("dear") else Hud.GOLD.lightened(0.3))


# At the top right, unless `foot` tells how far down its lower edge is at the left.
func _add_mark(text: String, color: Color, foot := 0.0) -> void:
	var mark := CutPanel.new(color, 5.0)
	mark.fill = DARK
	mark.fill_end = DARK
	mark.size = Vector2(18 + text.length() * 8, 22)
	mark.position = Vector2(3, foot - mark.size.y - 3) if foot else Vector2(size.x - mark.size.x - 3, 4)
	mark.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(mark)
	_add_line(text, 12, mark.get_rect(), color.lightened(0.5))


func _add_line(text: String, letters: int, place: Rect2, color := Color.WHITE) -> Label:
	var label := _hud.text_label(text, letters, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if place.size.y >= ROOM_FOR_TWO_LINES:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		# A long name is a little smaller before it is cut off.
		var wide := _hud.look.default_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
		label.add_theme_font_size_override("font_size", clampi(int(letters * place.size.x / maxf(wide, 1.0)), mini(LEAST_LETTERS, letters), letters))
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_constant_override("line_spacing", -3)
	label.position = place.position
	label.size = place.size
	add_child(label)
	return label


# A finger that stays asks for a closer look.
func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		return
	var press := Time.get_ticks_msec()
	_press = press
	await get_tree().create_timer(HOLD_TIME).timeout
	var still: bool = event.global_position.distance_to(get_global_mouse_position()) < Hud.TAP_SLOP
	if _press == press and still and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_press = -1
		held.emit()
