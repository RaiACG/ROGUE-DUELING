class_name TextField
extends LineEdit
## A line the player writes in: a pane like all others (cut_panel.gd), golden while it is written in. One that searches has
## a magnifier.

const LETTERS := 18
const INDENT := 14.0
const CORNER := 9.0
const LENS := 6.0 # the magnifier's radius
const LENS_ROOM := 26.0
const HINT := Color(1, 1, 1, 0.45)

var _pane := CutPanel.new(Hud.BLUE.darkened(0.2), CORNER)
var _searches := false


func _init(hint: String, place: Rect2, searches := true) -> void:
	placeholder_text = hint
	position = place.position
	size = place.size
	_searches = searches
	add_theme_font_size_override("font_size", LETTERS)
	add_theme_color_override("font_placeholder_color", HINT)
	add_theme_color_override("caret_color", Hud.GOLD)
	var room := StyleBoxEmpty.new()
	room.content_margin_left = INDENT + (LENS_ROOM if searches else 0.0)
	room.content_margin_right = INDENT
	for state: String in ["normal", "focus", "read_only"]:
		add_theme_stylebox_override(state, room)
	_pane.show_behind_parent = true
	_pane.mouse_filter = MOUSE_FILTER_IGNORE
	_pane.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_pane)
	focus_entered.connect(_light.bind(Hud.GOLD))
	focus_exited.connect(_light.bind(Hud.BLUE.darkened(0.2)))


func _light(color: Color) -> void:
	_pane.rim = color
	queue_redraw()


func _draw() -> void:
	if not _searches:
		return
	var middle := Vector2(INDENT + LENS, size.y / 2 - 1)
	var ink := Hud.GOLD if has_focus() else Hud.BLUE.lightened(0.4)
	draw_arc(middle, LENS, 0, TAU, 32, ink, 2.0, true)
	var way := Vector2.ONE.normalized()
	draw_line(middle + way * LENS, middle + way * LENS * 2.0, ink, 2.6, true)
