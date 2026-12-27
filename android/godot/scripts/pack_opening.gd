class_name PackOpening
extends Control
## The opening of a booster over the page of its cards (run_screen.gd): the pack waits for a tap, light cuts it open, the
## cards fly out to their places on the page and turn over, the rarest at the end. A tap on the way there skips the rest.
## Without a pack the cards are dealt at once, from above.

signal heard(sound: String, pitch: float, volume: float)
signal finished

const PACK := preload("res://shaders/pack.gdshader")
const LIGHT := preload("res://shaders/pack_light.gdshader")
const CREASES := preload("res://art/packs/foil.webp")
const GLINT := preload("res://art/particles/star_09.png")
## Parts of the pack in its shader.
const STRIP := 1.0
const REST := 2.0
const SEAM := 0.1
## The pack's height as a share of the display's, and its shape until its picture is there.
const PACK_HEIGHT := 0.68
const PACK_SHAPE := 0.5
const PACK_WIDEST := 0.56
const FLOAT := 7.0 # how far it bobs, and how fast
const FLOAT_SPEED := 1.7
const LEAN := 0.022
const HINT_SIZE := 19
const ENTER_TIME := 0.5
const TREMBLE_TIME := 0.3
const TREMBLE := 5.0
const CUT_TIME := 0.26
const STRIP_TIME := 0.7
const CARD_IN_PACK := 0.78 # a card's width inside the pack, as a share of the pack's
const FLIGHT := 0.46
const FLIGHT_STEP := 0.065
const TURN_TIME := 0.34
const RARE_TURN_TIME := 0.46
const TURN_STEP := 0.08
## A rare card waits a moment before it turns, in a light of its colour.
const RARE_PAUSE := 0.32
const RARE_LIGHT := 2.7
const RARE_SWELL := 1.16
const RARE_REST := 0.4 # what stays of that light
const LEAVE_TIME := 0.3
const IDLE_LIGHT := 0.3
const BURST_LIGHT := 1.7
const CARDS_LIGHT := 0.34
const GLINTS := 46

## Darkness and light, for the page to put behind the cards.
var backdrop := Control.new()
var _hud: Hud
var _area: Rect2
var _cells: Array[RunCell]
var _backs: Array[TurningCard] = []
var _pack := Control.new()
var _strip: TextureRect
var _rest: TextureRect
var _shade := ColorRect.new()
var _light := ColorRect.new()
var _hint: Label
var _tint := Hud.BLUE.lightened(0.3)
var _home := Vector2.ZERO # the pack's middle
var _age := 0.0
var _opening := false
var _packed := true # whether there is a pack
var _tweens: Array[Tween] = []


## `cells`: the page's cards, which stay hidden until they are turned over here. `area`: the display's part to stay in.
func _init(hud: Hud, picture: String, cells: Array[RunCell], area: Rect2) -> void:
	_hud = hud
	_cells = cells
	_area = area
	mouse_filter = MOUSE_FILTER_STOP
	var best := Finish.BASIC
	for cell in cells:
		cell.modulate.a = 0.0
		cell.pivot_offset = cell.size / 2
		var finish := Finish.of(int(cell.item.id))
		if finish > best:
			best = finish
			_tint = _color_of(cell)
	_packed = picture != ""
	_home = area.position + area.size * Vector2(0.5, 0.47)
	_add_light()
	_add_pack(picture)
	_hint = hud.text_label("TAP TO OPEN", HINT_SIZE, Color.WHITE)
	_hint.size = Vector2(area.size.x, 30)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.position = Vector2(area.position.x, _home.y + _pack.size.y / 2 + 22)
	add_child(_hint)


func _color_of(cell: RunCell) -> Color:
	return CardFacts.COLORS.get(Finish.rarity(int(cell.item.id)), Hud.GOLD)


func _add_light() -> void:
	_shade.color = Color(0.0, 0.004, 0.016, 0.5)
	_light.material = ShaderMaterial.new()
	_light.material.shader = LIGHT
	_light.material.set_shader_parameter("tint", _tint)
	backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	for sheet: ColorRect in [_shade, _light]:
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
		backdrop.add_child(sheet)


func _add_pack(picture: String) -> void:
	_pack.mouse_filter = MOUSE_FILTER_IGNORE
	_rest = _pack_part(0.0)
	_strip = _pack_part(STRIP)
	_strip.visible = false
	_shape_pack(PACK_SHAPE)
	add_child(_pack)
	PictureBook.fetch(picture, _take_picture)


func _pack_part(part: float) -> TextureRect:
	var sheet := TextureRect.new()
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.material = ShaderMaterial.new()
	sheet.material.shader = PACK
	sheet.material.set_shader_parameter("creases", CREASES)
	sheet.material.set_shader_parameter("part", part)
	sheet.material.set_shader_parameter("tint", _tint)
	_pack.add_child(sheet)
	return sheet


func _take_picture(texture: Texture2D) -> void:
	_rest.texture = texture
	_strip.texture = texture
	_shape_pack(texture.get_width() / float(texture.get_height()))


func _shape_pack(shape: float) -> void:
	var height := minf(_area.size.y * PACK_HEIGHT, _area.size.x * PACK_WIDEST / shape)
	_pack.size = Vector2(height * shape, height)
	_pack.pivot_offset = _pack.size / 2
	for part: TextureRect in [_rest, _strip]:
		part.size = _pack.size
		part.pivot_offset = _pack.size * Vector2(0.5, SEAM / 2)


func _ready() -> void:
	size = get_viewport_rect().size
	for sheet: ColorRect in [_shade, _light]:
		sheet.size = size
	_light.material.set_shader_parameter("size", size)
	_light.material.set_shader_parameter("heart", _home / size)
	if not _packed:
		_opening = true
		_pack.visible = false
		_hint.visible = false
		_shade.visible = false
		_deal()
		return
	heard.emit("draw", 0.8, 0.0)
	_pack.scale = Vector2.ONE * 0.7
	_pack.modulate.a = 0.0
	_hint.modulate.a = 0.0
	var tween := _tween().set_parallel()
	tween.tween_property(_pack, "scale", Vector2.ONE, ENTER_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_pack, "modulate:a", 1.0, ENTER_TIME * 0.5)
	tween.tween_method(_shine, 0.0, IDLE_LIGHT, ENTER_TIME)
	tween.tween_property(_hint, "modulate:a", 1.0, 0.25).set_delay(ENTER_TIME)


func _tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


func _shine(power: float) -> void:
	_light.material.set_shader_parameter("power", power)


func _process(delta: float) -> void:
	if _opening:
		return
	_age += delta
	_pack.position = _home - _pack.size / 2 + Vector2(0, sin(_age * FLOAT_SPEED) * FLOAT)
	_pack.rotation = sin(_age * FLOAT_SPEED * 0.63) * LEAN
	_hint.self_modulate.a = 0.65 + 0.35 * sin(_age * 4.0)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	accept_event()
	if _opening:
		_leave()
	else:
		_open()


# --- the opening, step by step ---


func _open() -> void:
	_opening = true
	heard.emit("charge", 1.25, -4.0)
	var tween := _tween()
	tween.tween_property(_hint, "modulate:a", 0.0, 0.1)
	var rest := _home - _pack.size / 2
	tween.parallel().tween_method(_tremble.bind(rest), 0.0, 1.0, TREMBLE_TIME)
	tween.parallel().tween_property(_pack, "scale", Vector2.ONE * 0.94, TREMBLE_TIME)
	tween.tween_callback(heard.emit.bind("aim", 1.5, -2.0))
	tween.tween_method(func(share: float) -> void: _rest.material.set_shader_parameter("cut", share), 0.0, 1.0, CUT_TIME)
	tween.tween_callback(_burst)


func _tremble(share: float, rest: Vector2) -> void:
	_pack.rotation = sin(share * 40.0) * LEAN * share
	_pack.position = rest + Vector2(sin(share * 57.0), cos(share * 43.0)) * TREMBLE * share


func _burst() -> void:
	heard.emit("burst", 1.2, -3.0)
	_rest.material.set_shader_parameter("part", REST)
	_strip.material.set_shader_parameter("cut", 1.0)
	_strip.visible = true
	var tween := _tween().set_parallel()
	tween.tween_property(_pack, "scale", Vector2.ONE * 1.05, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_method(_shine, BURST_LIGHT, CARDS_LIGHT, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(func(glow: float) -> void: _rest.material.set_shader_parameter("glow", glow), 1.6, 0.4, 0.6)
	tween.tween_property(_strip, "position", Vector2(_pack.size.x * 0.7, -_pack.size.y * 0.42), STRIP_TIME) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_strip, "rotation", 1.9, STRIP_TIME)
	tween.tween_property(_strip, "modulate:a", 0.0, STRIP_TIME * 0.5).set_delay(STRIP_TIME * 0.5)
	_add_glints(_home - Vector2(0, _pack.size.y * (0.5 - SEAM)), _tint, GLINTS, 420.0)
	_deal()


# The cards leave the pack's mouth behind its front, and lie face down where they belong.
func _deal() -> void:
	var mouth := _home - Vector2(0, _pack.size.y * (0.5 - SEAM)) if _packed else Vector2(_home.x, -_pack.size.y)
	for i in _cells.size():
		var cell := _cells[i]
		var back := TurningCard.new(_hud.art, cell.size)
		var small := Vector2.ONE * _pack.size.x * CARD_IN_PACK / cell.size.x
		back.scale = small
		back.position = (_home if _packed else mouth) - cell.size / 2
		_backs.append(back)
		add_child(back)
		move_child(back, _pack.get_index())
		var tween := _tween()
		tween.tween_interval(i * FLIGHT_STEP)
		tween.tween_callback(heard.emit.bind("draw", 1.0 + i * 0.04, -5.0))
		tween.tween_property(back, "position:y", mouth.y - cell.size.y / 2 - _pack.size.y * 0.3, FLIGHT * 0.4) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(func() -> void: back.move_to_front())
		tween.tween_property(back, "position", cell.global_position - global_position, FLIGHT * 0.6) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(back, "scale", Vector2.ONE, FLIGHT * 0.6)
		tween.parallel().tween_property(back, "rotation", 0.0, FLIGHT * 0.6).from((randf() - 0.5) * 0.7)
	var after := _tween()
	after.tween_interval(_cells.size() * FLIGHT_STEP)
	after.tween_property(_pack, "position:y", size.y * 1.05, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	after.parallel().tween_property(_pack, "modulate:a", 0.0, 0.45)
	after.tween_interval(maxf(FLIGHT - 0.45, 0.0) + 0.1)
	after.tween_callback(_turn_all)


# Common cards turn one after the other, then every rare one alone.
func _turn_all() -> void:
	var order := range(_cells.size())
	var finish_of := func(at: int) -> int: return Finish.of(int(_cells[at].item.id))
	order.sort_custom(func(a: int, b: int) -> bool:
		return a < b if finish_of.call(a) == finish_of.call(b) else finish_of.call(a) < finish_of.call(b))
	var tween := _tween()
	for at: int in order:
		if finish_of.call(at) == Finish.BASIC:
			tween.tween_callback(_turn.bind(at, false))
			tween.tween_interval(TURN_STEP)
		else:
			tween.tween_interval(RARE_PAUSE)
			tween.tween_callback(_turn.bind(at, true))
	tween.tween_interval(RARE_TURN_TIME + RARE_PAUSE)
	tween.tween_callback(_leave)


func _turn(at: int, rare: bool) -> void:
	var cell := _cells[at]
	var card := _backs[at]
	heard.emit("card", 1.0 + at * 0.03, 0.0)
	if rare:
		heard.emit("ace", 1.0, -4.0)
		_light_up(card, _color_of(cell))
		card.move_to_front()
	var cards := _hud.thumbs if cell.item.get("small") else _hud.art
	var time := RARE_TURN_TIME if rare else TURN_TIME
	var tween := _tween()
	card.turn(tween, cards.texture(int(cell.item.id)), time).set_ease(Tween.EASE_IN_OUT)
	if rare:
		tween.parallel().tween_property(card, "scale", Vector2.ONE * RARE_SWELL, time).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		card.visible = false
		cell.scale = card.scale
		cell.modulate.a = 1.0)
	if rare:
		tween.tween_property(cell, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


# The light around a rare card; it fades while the card settles.
func _light_up(back: TextureRect, color: Color) -> void:
	var middle := back.position + back.size / 2
	var glow := TextureRect.new()
	glow.texture = _soft_light()
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = MOUSE_FILTER_IGNORE
	glow.size = Vector2.ONE * back.size.y * RARE_LIGHT
	glow.position = middle - glow.size / 2
	glow.pivot_offset = glow.size / 2
	glow.modulate = color
	glow.material = _adding()
	backdrop.add_child(glow)
	var tween := _tween()
	tween.tween_property(glow, "scale", Vector2.ONE, 0.2).from(Vector2.ONE * 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(glow, "modulate:a", RARE_REST, 0.7)
	_add_glints(middle, color.lightened(0.4), int(GLINTS / 2.0), 230.0)


static func _soft_light() -> GradientTexture2D:
	var light := GradientTexture2D.new()
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.gradient = Gradient.new()
	light.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	light.gradient.colors = PackedColorArray([Color.WHITE, Color(0.35, 0.35, 0.35), Color.BLACK])
	return light


static func _adding() -> CanvasItemMaterial:
	var adding := CanvasItemMaterial.new()
	adding.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return adding


func _add_glints(at: Vector2, color: Color, count: int, speed: float) -> void:
	var glints := CPUParticles2D.new()
	glints.texture = GLINT
	glints.material = _adding()
	glints.position = at
	glints.amount = count
	glints.one_shot = true
	glints.explosiveness = 0.96
	glints.lifetime = 1.1
	glints.direction = Vector2.UP
	glints.spread = 180.0
	glints.gravity = Vector2(0, 160)
	glints.initial_velocity_min = speed * 0.25
	glints.initial_velocity_max = speed
	glints.damping_min = speed * 0.6
	glints.damping_max = speed
	glints.angular_velocity_max = 200.0
	glints.scale_amount_min = 0.015
	glints.scale_amount_max = 0.075
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(color, 0.0)])
	glints.color_ramp = fade
	add_child(glints)


# All cards lie face up; what hid the page goes.
func _leave() -> void:
	set_process(false)
	mouse_filter = MOUSE_FILTER_IGNORE
	for tween in _tweens:
		tween.kill()
	for back in _backs:
		back.visible = false
	for cell in _cells:
		cell.modulate.a = 1.0
		cell.scale = Vector2.ONE
	finished.emit()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, LEAVE_TIME)
	tween.parallel().tween_property(backdrop, "modulate:a", 0.0, LEAVE_TIME * 3)
	tween.tween_callback(backdrop.queue_free)
	tween.tween_callback(queue_free)
