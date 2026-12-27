class_name RunSheet
extends Control
## A closer look at an item of a roguelike screen: its picture in full size, what it does and what can be done with it.

signal sent(send: Array)

const GAP := Hud.MARGIN
const LARGEST := Vector2(760, 480)
const BUTTON := 50.0
const SHADE := Color(0.004, 0.008, 0.02, 0.78)
const SETTLE := 0.2
## Letters of a long text shrink to the least before it has to scroll.
const LETTERS := 15
const LEAST_LETTERS := 12
const CAPTION_LETTERS := 12
## Above the relic won: a name and what else there is to win.
const PRIZE_HEAD := 122.0
const CURSED_PRIZE := 2 # lines of what the relic does, beside curses on an upright display
const REWARD_CAPTION := "VICTORY REWARD"
const REWARD_CAPTION_HEIGHT := 24.0
const REWARD_LINE := 28.0 # what is won besides the relic
const TALL_TEXT := 210.0 # below the picture on an upright display
## Curses must be in sight without scrolling: each makes the sheet this much higher, or the picture of an upright one
## smaller, down to the least.
const CURSE_ROOM := 58.0
const LEAST_PICTURE := 0.17 # of the display's height
const TALL_PRIZE := 130.0 # more of it for a relic to win
const TALL_CARD := 70.0 # and for what a card does
const WORDLESS := 42.0 # what an upright sheet has to spare below a duelist's name when nothing more is told

var _hud: Hud
var _item: Dictionary
var _panel: CutPanel
var _text := RichTextLabel.new()
var _reading: CardReading # instead of the text, for a card


func _init(hud: Hud, item: Dictionary, area: Rect2, color: Color) -> void:
	_hud = hud
	_item = item
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.size = area.end * 2
	shade.position = -area.size / 2
	shade.mouse_filter = MOUSE_FILTER_STOP
	hud.on_tap(shade, queue_free)
	add_child(shade)
	var tall := area.size.y > area.size.x
	var picture_size := _picture_size(area, tall)
	var buttons := _buttons()
	if item.kind == "relic":
		color = RunCell.RELIC
	_panel = CutPanel.new(color, 16.0)
	_panel.size = _panel_size(area, tall, picture_size, buttons.size())
	_panel.position = area.get_center() - _panel.size / 2
	_panel.mouse_filter = MOUSE_FILTER_STOP
	add_child(_panel)
	if picture_size != Vector2.ZERO:
		_add_picture(picture_size, tall, color)
	var room := Rect2(Vector2(GAP * 1.6, GAP), _panel.size - Vector2(GAP * 3.2, GAP * 2))
	if tall:
		room = room.grow_side(SIDE_TOP, -picture_size.y - GAP if picture_size.y else 0.0)
	else:
		room = room.grow_side(SIDE_LEFT, -picture_size.x - GAP if picture_size.x else 0.0)
	var buttons_height := _add_buttons(buttons, room, color)
	_text.bbcode_enabled = true
	_text.position = room.position
	_text.size = room.size - Vector2(0, buttons_height)
	if _item.has("prize"):
		_add_prize(color, tall)
	if _item.has("reward"):
		_add_reward(_item.reward)
	if item.kind == "card":
		_reading = CardReading.new(hud, Rect2(_text.position, _text.size), CardReading.MIDDLE if tall else CardReading.LARGE)
		_panel.add_child(_reading)
	else:
		_panel.add_child(_text)
		_write()


func _ready() -> void:
	_panel.pivot_offset = _panel.size / 2
	_panel.scale = Vector2.ONE * 0.9
	modulate.a = 0
	var tween := create_tween().set_parallel()
	tween.tween_property(_panel, "scale", Vector2.ONE, SETTLE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, SETTLE * 0.7)
	if _item.kind == "card":
		_hud.learned.connect(_on_learned)
		_read_card()


func _picture_size(area: Rect2, tall: bool) -> Vector2:
	if _item.kind == "word":
		return Vector2.ZERO
	var shape: float = RunCell.SHAPES[_item.kind]
	var height := minf(area.size.y * (0.34 if tall else 0.86), LARGEST.y - GAP * 3)
	var width := minf(height / shape, area.size.x * (0.8 if tall else 0.4))
	var curses := _curse_room()
	if curses and tall:
		width = maxf(height - curses, area.size.y * LEAST_PICTURE) / shape
	elif curses:
		return Vector2(width, minf(width * shape + curses, area.size.y - GAP * 3))
	if tall and _item.kind == "person":
		# As wide as the sheet.
		return Vector2(area.size.x - GAP * 4, width * shape + _spare())
	return Vector2(width, width * shape)


func _spare() -> float:
	var told: bool = _item.get("text") or _item.get("curses") or _item.has("unlock") or not _item.has("prize")
	return 0.0 if told else WORDLESS


func _curse_room() -> float:
	return _item.get("curses", []).size() * CURSE_ROOM


func _panel_size(area: Rect2, tall: bool, picture: Vector2, buttons: int) -> Vector2:
	if picture == Vector2.ZERO:
		return Vector2(minf(area.size.x - GAP, 420), 210)
	if tall:
		var text := TALL_TEXT + (TALL_PRIZE if _item.has("prize") else 0.0) + _curse_room()
		if _item.kind == "card":
			text += TALL_CARD
		if _item.kind == "person":
			text -= _spare()
		return Vector2(area.size.x - GAP, minf(area.size.y - GAP, picture.y + text + ceili(buttons / 2.0) * (BUTTON + GAP)))
	return Vector2(minf(area.size.x, LARGEST.x), minf(area.size.y, picture.y + GAP * 3))


func _add_picture(picture_size: Vector2, tall: bool, color: Color) -> void:
	var picture := _hud.card_picture(int(_item.id)) if _item.kind == "card" else RunCell.make_picture(_item, color, _hud)
	picture.size = picture_size
	picture.position = Vector2((_panel.size.x - picture_size.x) / 2 if tall else GAP * 1.5, GAP * 1.5)
	_panel.add_child(picture)


# The relic to win stands at the foot of the text, with as much of what it does as there is room for.
func _add_prize(color: Color, tall: bool) -> void:
	var most := int((_text.size.y - PRIZE_HEAD - RunCell.BESIDE_NAME) / RunCell.TOLD_LINE) - 1
	var lines := CURSED_PRIZE if _curse_room() and tall else maxi(most, RunCell.BESIDE_MOST)
	var prize := RunCell.new(_hud, RunCell.telling_all(_item.prize, _text.size.x, lines), _text.size.x, color)
	_text.size.y -= prize.size.y + GAP
	prize.position = _text.position + Vector2(0, _text.size.y)
	_panel.add_child(prize)


# Under a caption with a fine line: what is won besides the relic.
func _add_reward(reward: String) -> void:
	var width := _text.size.x
	_text.size.y -= REWARD_CAPTION_HEIGHT + REWARD_LINE + GAP / 2
	var top := _text.position + Vector2(0, _text.size.y)
	var caption := _hud.text_label(REWARD_CAPTION, CAPTION_LETTERS, Hud.GOLD.lightened(0.3))
	caption.position = top
	_panel.add_child(caption)
	var line := ColorRect.new()
	line.color = Color(Hud.GOLD, 0.4)
	line.position = top + Vector2(0, REWARD_CAPTION_HEIGHT - 3)
	line.size = Vector2(width, 1)
	_panel.add_child(line)
	var words := _hud.text_label(reward, LETTERS + 1)
	words.position = top + Vector2(0, REWARD_CAPTION_HEIGHT)
	words.size = Vector2(width, REWARD_LINE)
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_panel.add_child(words)


# The item's own action first, then its extras, last the way back.
func _buttons() -> Array:
	var buttons := []
	if _item.has("verb"):
		var label: String = _item.verb
		if _item.has("price"):
			label += "  ·  " + _item.price
		buttons.append({
			"label": label, "send": _item.send, "primary": true, "disabled": _item.get("dear", false) or _item.get("sold", false),
		})
	if not _item.get("sold"):
		buttons.append_array(_item.get("extras", []).filter(func(what: Dictionary) -> bool:
			return not what.has("rarity") or Finish.can_become(int(_item.id), what.rarity)))
	buttons.append({"label": "BACK"})
	return buttons


# In rows of two, a main button over the full width; returns the height they take.
func _add_buttons(buttons: Array, room: Rect2, color: Color) -> float:
	var rows := [[]]
	for what: Dictionary in buttons:
		if what.get("primary"):
			rows[0].append(what)
			rows.append([])
		else:
			if rows[-1].size() == 2:
				rows.append([])
			rows[-1].append(what)
	var height := rows.size() * (BUTTON + GAP)
	for row in rows.size():
		if not rows[row]:
			continue
		var width: float = (room.size.x - GAP * (rows[row].size() - 1)) / rows[row].size()
		var letters := RunScreen.letters_for(rows[row], width)
		for i in rows[row].size():
			var what: Dictionary = rows[row][i]
			var place := Rect2(room.position.x + i * (width + GAP), room.end.y - height + GAP + row * (BUTTON + GAP), width, BUTTON)
			_panel.add_child(RunScreen.make_button(what, color, place, _press.bind(what), letters))
	return height


func _press(what: Dictionary) -> void:
	queue_free()
	if what.has("send"):
		sent.emit(what.send)


func _on_learned(code: int) -> void:
	if code == int(_item.id):
		_read_card()


# What the card does, once the engine has told it.
func _read_card() -> void:
	var info := _hud.card_text(int(_item.id))
	if info:
		_reading.fill(info)


func _write() -> void:
	var parts := PackedStringArray()
	parts.append("[font_size=28][b]%s[/b][/font_size]" % _item.name)
	var won: Array = [_item.get("reward", ""), _item.prize.name if _item.has("prize") else ""]
	var tags: Array = _item.get("tags", []).filter(func(tag: String) -> bool: return tag not in won)
	if tags:
		parts.append("[color=#ffd37a]%s[/color]" % ", ".join(tags))
	if _item.get("text"):
		parts.append(_item.text)
	if _item.has("unlock"):
		var task: Dictionary = _item.unlock
		parts.append("[color=#ffd37a]How to unlock  ·  %d / %d[/color]\n%s" % [task.value, task.target, task.text])
	for curse: Dictionary in _item.get("curses", []):
		parts.append("[color=#ff8088]%s[/color]\n%s" % [curse.name, curse.text])
	_text.text = ("\n" if _curse_room() else "\n\n").join(parts)
	for letters in range(LETTERS, LEAST_LETTERS - 1, -1):
		_text.add_theme_font_size_override("normal_font_size", letters)
		if _text.get_content_height() <= _text.size.y:
			break
