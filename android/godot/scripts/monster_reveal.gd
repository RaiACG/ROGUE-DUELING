class_name MonsterReveal
extends Control
## A summoned ace fills the display: the monster itself out of its card, or its artwork in a slanted pane, before the
## power of its attribute (reveal.gdshader). Beside it, or below it on a tall display,
## stands its NameTitle.

const STAGE := preload("res://shaders/reveal.gdshader")
## Where the pane lies along the display's longer side.
const EDGES_WIDE := Vector2(0.4, 0.95)
const EDGES_TALL := Vector2(0.05, 0.6)
## The middle of the monster, as shares of the display.
const MIDDLE_WIDE := Vector2(0.68, 0.48)
const MIDDLE_TALL := Vector2(0.5, 0.36)
## The height of a monster or a card that stands there itself, as a share of the display's.
const HERO_HEIGHT := 1.0
const CARD_HEIGHT := 0.8
## How long a card rests before its monster bursts out, and the height of it that leaves room above.
const BURST_DELAY := 0.34
const BURST_HEIGHT := 0.68
const OPEN_TIME := 0.18
const GROW_TIME := 0.3
const GROW_FROM := 0.78
const PANE_TIME := 0.25 # in which a pane appears whose artwork arrived late
const DRIFT := 1.05 # how large it has grown when it leaves
## The title: the width of its column, its distance from the sides and where it ends, as shares of the display.
const TITLE_WIDE := 0.345
const TITLE_TALL := 0.88
const TITLE_MARGIN := 0.05
const TITLE_END := 0.94

var _hud: Hud
var _look := ShaderMaterial.new()
var _stage := ColorRect.new()
var _storm := SummonStorm.new()
var _title: NameTitle
var _foe := false


func _init(hud: Hud, event: Dictionary, color: Color) -> void:
	_hud = hud
	_foe = int(event.at.p) == 1
	_title = NameTitle.new(color, _foe)
	mouse_filter = MOUSE_FILTER_IGNORE
	_stage.mouse_filter = MOUSE_FILTER_IGNORE
	_look.shader = STAGE
	_look.set_shader_parameter("tint", color)
	_storm.set_look("tint", color)
	_storm.set_look("mirrored", float(_foe))
	_look.set_shader_parameter("storm", _storm.get_texture())
	_storm.set_look("attribute", Strikes.attribute_of(int(event.attribute)))
	_look.set_shader_parameter("window", Hud.window_uniform(int(event.code)))
	_look.set_shader_parameter("mirrored", float(_foe))
	_stage.material = _look
	add_child(_storm)
	add_child(_stage)


## `at_once`: it fills the display from the start, instead of opening over the table.
func play(event: Dictionary, time: float, at_once := false) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var view := get_parent_control().size
	var tall := view.y > view.x
	var middle := MIDDLE_TALL if tall else MIDDLE_WIDE
	var edges := EDGES_TALL if tall else EDGES_WIDE
	if _foe and not tall:
		# The opponent's scene is laid out the other way round.
		middle.x = 1.0 - middle.x
		edges = Vector2(1.0 - edges.y, 1.0 - edges.x)
	_look.set_shader_parameter("size", view)
	_storm.draw_as(get_window().size)
	_storm.set_look("size", view)
	_look.set_shader_parameter("edges", edges)
	_storm.set_look("middle", middle)
	var tween := create_tween().set_parallel()
	tween.tween_method(_set_age, 0.0, 1.0, time)
	if at_once:
		_set_open(1.0)
	else:
		tween.tween_method(_set_open, 0.0, 1.0, OPEN_TIME)
	var picture := _standing(int(event.code), view)
	_look.set_shader_parameter("pane", 0.0)
	if not picture:
		_fill_pane(int(event.code))
	else:
		add_child(picture)
		picture.position = view * middle - picture.size / 2
		if picture is LivingCard:
			# The monster reaches out above its card.
			picture.position.y += view.y * (1.0 - BURST_HEIGHT) * 0.12
		_grow(tween, picture, time)
	_title.fill(event, view.x * (TITLE_TALL if tall else TITLE_WIDE), NameTitle.BELOW if tall else NameTitle.BESIDE)
	var margin := view.x * TITLE_MARGIN
	_title.position = Vector2(view.x - margin - _title.size.x if _foe else margin, view.y * TITLE_END - _title.size.y)
	add_child(_title)
	tween.tween_callback(_rest_table.bind(true)).set_delay(OPEN_TIME)
	tween.tween_callback(_rest_table.bind(false)).set_delay(time - OPEN_TIME)
	tween.tween_method(_set_open, 1.0, 0.0, OPEN_TIME).set_delay(time - OPEN_TIME)
	tween.tween_property(self, "modulate:a", 0.0, OPEN_TIME).set_delay(time - OPEN_TIME)
	tween.chain().tween_callback(queue_free)


# The pane shows its artwork; until its scan is there the power of the attribute stands alone.
func _fill_pane(code: int) -> void:
	var picture := _hud.art.texture(code)
	var late := not _hud.art.is_ready(code)
	while not _hud.art.is_ready(code):
		await _hud.art.changed
		picture = _hud.art.texture(code)
	_look.set_shader_parameter("picture", picture)
	if late:
		create_tween().tween_property(_look, "shader_parameter/pane", 1.0, PANE_TIME)
	else:
		_look.set_shader_parameter("pane", 1.0)


func _rest_table(rests: bool) -> void:
	get_viewport().disable_3d = rests


func _exit_tree() -> void:
	_rest_table(false)


func _set_age(age: float) -> void:
	_look.set_shader_parameter("age", age)
	_storm.set_look("age", age)
	_title.set_age(age)


func _set_open(share: float) -> void:
	_look.set_shader_parameter("open", share)


# It comes out of the storm and keeps coming closer, slowly.
func _grow(tween: Tween, node: Control, time: float) -> void:
	node.pivot_offset = node.size / 2
	node.scale = Vector2.ONE * GROW_FROM
	node.modulate = Color(3, 3, 3, 0)
	tween.tween_property(node, "modulate", Color.WHITE, GROW_TIME)
	tween.tween_property(node, "scale", Vector2.ONE, GROW_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "scale", Vector2.ONE * DRIFT, time - GROW_TIME).set_delay(GROW_TIME)


# What stands on the stage itself: a card that breaks its frame, a monster bursting out of its card, or the monster alone;
# null when the artwork is shown in the pane.
func _standing(code: int, view: Vector2) -> Control:
	var room := minf(view.y, view.x * 1.15)
	if CardArt.is_overframe(code):
		var card := _hud.card_picture(code)
		card.size = Vector2(Places.CARD.x / Places.CARD.y, 1.0) * room * CARD_HEIGHT
		return card
	if CardArt.can_break_out(code):
		var living := LivingCard.new(_hud, code, room * BURST_HEIGHT * Places.CARD.x / Places.CARD.y)
		living.step_out(LivingCard.BURST, BURST_DELAY)
		return living
	if not CardArt.has_hero(code):
		return null
	var hero := TextureRect.new()
	hero.texture = CardArt.hero(code)
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.mouse_filter = MOUSE_FILTER_IGNORE
	hero.size = Vector2.ONE * room * HERO_HEIGHT
	return hero
