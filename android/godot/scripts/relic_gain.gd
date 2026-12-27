class_name RelicGain
extends Control
## A relic the player has just gained, over the page of the run that follows: its picture rises in golden light with its
## name and what it does, then it flies to where the run keeps its relics: after a while, which is longer for one that was
## not read before, or at a tap. Several come one after the other.

signal heard(sound: String, pitch: float, volume: float)

const RAYS := preload("res://shaders/pack_light.gdshader")
const TINT := Color(1.0, 0.72, 0.3)
const PICTURE_SHARE := Vector2(0.62, 0.44) # of the display, at most
const CAPTION := "RELIC GAINED"
const CAPTION_SIZE := 14
const NAME_SIZE := 34
const TEXT_SIZE := 17
const TEXT_WIDTH := 540.0
const TEXT_ROOM := 120.0
const GAP := 14.0
const LINE := 1.4 # a line's height, in letters
const LINE_SPACING := -3
const RISE := 60.0
const ENTER_TIME := 0.45
const WORDS_LATE := 0.18
const LIGHT := 0.85
const FLARE := 1.9
const STAY := 1.7 # when read before
const READ := 5.0
const FLY_TIME := 0.42
const SHADE := Color(0.0, 0.004, 0.016, 0.86)

var _hud: Hud
var _relics: Array
var _area: Rect2
var _goal: Vector2 # where the run keeps its relics
var _shade := ColorRect.new()
var _light := ColorRect.new()
var _stage: Control
var _words: Control
var _leaving: Tween


## `relics`: the items of the host, each with `read`: whether the player has read it before.
func _init(hud: Hud, relics: Array, area: Rect2, goal: Vector2) -> void:
	_hud = hud
	_relics = relics
	_area = area
	_goal = goal
	mouse_filter = MOUSE_FILTER_STOP
	_shade.color = SHADE
	_light.material = ShaderMaterial.new()
	_light.material.shader = RAYS
	_light.material.set_shader_parameter("tint", TINT)
	for sheet: ColorRect in [_shade, _light]:
		sheet.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(sheet)


func _ready() -> void:
	size = get_viewport_rect().size
	_shade.size = size
	_light.size = size
	_light.material.set_shader_parameter("size", size)
	_shade.create_tween().tween_property(_shade, "modulate:a", 1.0, ENTER_TIME * 0.5).from(0.0)
	_show(_relics[0])


func _show(relic: Dictionary) -> void:
	heard.emit("light_launch", 1.0, -4.0)
	var picture := Vector2.ONE * minf(_area.size.x * PICTURE_SHARE.x, _area.size.y * PICTURE_SHARE.y)
	picture.y *= RunCell.SHAPES.relic
	var height := picture.y + GAP + (CAPTION_SIZE + NAME_SIZE) * LINE + TEXT_ROOM
	var top := _area.position.y + (_area.size.y - height) / 2
	_stage = _framed(relic, picture)
	_stage.position = Vector2(_area.get_center().x - picture.x / 2, top)
	_light.material.set_shader_parameter("heart", (_stage.position + picture / 2) / size)
	add_child(_stage)
	_words = _written(relic, top + picture.y + GAP)
	add_child(_words)
	var tween := create_tween().set_parallel()
	tween.tween_property(_stage, "position:y", top, ENTER_TIME).from(top + RISE) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(_stage, "scale", Vector2.ONE, ENTER_TIME).from(Vector2.ONE * 0.6).set_ease(Tween.EASE_OUT) \
			.set_trans(Tween.TRANS_BACK)
	tween.tween_property(_stage, "modulate:a", 1.0, ENTER_TIME * 0.4).from(0.0)
	tween.tween_property(_words, "modulate:a", 1.0, ENTER_TIME).from(0.0).set_delay(WORDS_LATE)
	tween.tween_method(_shine, FLARE, LIGHT, ENTER_TIME * 2)
	_leaving = create_tween()
	_leaving.tween_callback(_leave).set_delay(ENTER_TIME + (STAY if relic.read else READ))


func _framed(relic: Dictionary, room: Vector2) -> Control:
	var pane := CutPanel.new(Color(Hud.GOLD, 0.95), RunCell.CORNER)
	pane.size = room
	pane.pivot_offset = room / 2
	pane.mouse_filter = MOUSE_FILTER_IGNORE
	var picture := RunCell.make_picture(relic, Hud.GOLD, _hud)
	picture.position = RunCell.PICTURE_INSET
	picture.size = room - RunCell.PICTURE_INSET - Vector2.ONE * RunCell.RIM
	for look: ShaderMaterial in [picture.material, picture.get_child(0).material]:
		CutPanel.frame(look, picture.position, room, RunCell.CORNER)
	pane.add_child(picture)
	return pane


# The words under the picture, from `top` on.
func _written(relic: Dictionary, top: float) -> Control:
	var words := Control.new()
	words.mouse_filter = MOUSE_FILTER_IGNORE
	var wide := minf(_area.size.x, TEXT_WIDTH)
	var title: Font = _hud.headline
	var letters := NAME_SIZE
	var room := _area.size.x - GAP
	while letters > TEXT_SIZE and title.get_string_size(relic.name, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	var lines := [
		[CAPTION, CAPTION_SIZE, Hud.GOLD, null, CAPTION_SIZE * LINE, _area.size.x],
		[relic.name, letters, Color.WHITE, title, NAME_SIZE * LINE, _area.size.x],
		[relic.text, TEXT_SIZE, Color(1, 1, 1, 0.85), null, TEXT_ROOM, wide],
	]
	for line: Array in lines:
		var label := _hud.text_label(line[0], line[1], line[2])
		if line[3]:
			label.add_theme_font_override("font", line[3])
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_constant_override("line_spacing", LINE_SPACING)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.position = Vector2(_area.get_center().x - line[5] / 2, top)
		label.size = Vector2(line[5], line[4])
		# A very long text ends in dots; YOUR RELICS has all of it.
		label.max_lines_visible = maxi(int(line[4] / label.get_line_height()), 1)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
		words.add_child(label)
		top += line[4]
	return words


func _shine(power: float) -> void:
	_light.material.set_shader_parameter("power", power)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		_leave()


# The relic flies to the others; the next one follows, or the page is free again.
func _leave() -> void:
	if not _stage:
		return
	_leaving.kill()
	heard.emit("swallow", 1.3, -6.0)
	_relics = _relics.slice(1)
	var stage := _stage
	_stage = null
	var tween := create_tween().set_parallel()
	tween.tween_property(stage, "position", _goal - stage.size / 2, FLY_TIME) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(stage, "scale", Vector2.ONE * 0.12, FLY_TIME).set_ease(Tween.EASE_IN)
	tween.tween_property(stage, "modulate:a", 0.0, FLY_TIME * 0.3).set_delay(FLY_TIME * 0.7)
	tween.tween_property(_words, "modulate:a", 0.0, FLY_TIME * 0.4)
	tween.tween_method(_shine, LIGHT, 0.0, FLY_TIME)
	if _relics.is_empty():
		mouse_filter = MOUSE_FILTER_IGNORE
		tween.tween_property(_shade, "modulate:a", 0.0, FLY_TIME)
	tween.chain().tween_callback(_after.bind([stage, _words]))


func _after(gone: Array) -> void:
	for part: Control in gone:
		part.queue_free()
	if _relics:
		_show(_relics[0])
	else:
		queue_free()
