class_name SummonStorm
extends SubViewport
## The storm behind a summoned ace (storm.gdshader) as a picture for its scene (monster_reveal.gd). It is soft light, so
## half of the display's points in each direction draw it as well as all of them, at a quarter of the work.

const STORM := preload("res://shaders/storm.gdshader")
const SHARPNESS := 0.5
const WARM_TIME := 0.3

var _look := ShaderMaterial.new()
var _pane := ColorRect.new()


## Draws it once, too small to see, so that it is ready when the first ace comes.
static func warm_up(parent: Control) -> void:
	var storm := SummonStorm.new()
	var shown := TextureRect.new()
	shown.size = Vector2.ONE
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown.texture = storm.get_texture()
	shown.add_child(storm)
	parent.add_child(shown)
	shown.create_tween().tween_callback(shown.queue_free).set_delay(WARM_TIME)


func _init() -> void:
	transparent_bg = true
	disable_3d = true
	render_target_update_mode = UPDATE_ALWAYS
	_look.shader = STORM
	_pane.material = _look
	add_child(_pane)
	draw_as(Vector2i.ONE * 2)


## Sets how many points the display has.
func draw_as(display: Vector2i) -> void:
	size = Vector2i(display * SHARPNESS)
	_pane.size = size


func set_look(part: String, value: Variant) -> void:
	_look.set_shader_parameter(part, value)
