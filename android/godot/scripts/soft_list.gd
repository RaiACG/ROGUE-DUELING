class_name SoftList
extends ScrollContainer
## A list that scrolls up and down, or sideways, and melts away at an end where more of it is waiting, instead of being
## cut off there.

## The length over which it melts away.
const MELT := 26.0

var _bar: ScrollBar # of the way it scrolls


func _init(place: Rect2, sideways := false) -> void:
	position = place.position
	size = place.size
	scroll_deadzone = int(Hud.TAP_SLOP)
	horizontal_scroll_mode = SCROLL_MODE_SHOW_NEVER if sideways else SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_DISABLED if sideways else SCROLL_MODE_SHOW_NEVER
	# What _draw() paints is not shown: it only says how much of the list can be seen where.
	clip_children = CLIP_CHILDREN_ONLY
	_bar = get_h_scroll_bar() if sideways else get_v_scroll_bar()
	_bar.value_changed.connect(func(_value: float) -> void: queue_redraw())
	_bar.changed.connect(queue_redraw)


## Whether what is on it may reach out over its edges for now.
func let_out(on: bool) -> void:
	clip_children = CLIP_CHILDREN_DISABLED if on else CLIP_CHILDREN_ONLY
	clip_contents = not on
	self_modulate.a = 0.0 if on else 1.0


func _draw() -> void:
	var length := size.x if _bar is HScrollBar else size.y
	var melt := minf(MELT, length / 2)
	var before := clampf(_bar.value / melt, 0.0, 1.0)
	var behind := clampf((_bar.max_value - _bar.page - _bar.value) / melt, 0.0, 1.0)
	_band(0.0, melt, 1.0 - before, 1.0)
	_band(melt, length - melt, 1.0, 1.0)
	_band(length - melt, length, 1.0, 1.0 - behind)


# A part of the list from `start` to `end` along the way it scrolls, and how much is seen of it at both.
func _band(start: float, end: float, seen_first: float, seen_last: float) -> void:
	if end <= start:
		return
	var first := Color(1, 1, 1, seen_first)
	var last := Color(1, 1, 1, seen_last)
	var corners := PackedVector2Array([Vector2(start, 0), Vector2(start, size.y), Vector2(end, size.y), Vector2(end, 0)])
	if _bar is VScrollBar:
		corners = PackedVector2Array([Vector2(0, start), Vector2(size.x, start), Vector2(size.x, end), Vector2(0, end)])
	draw_polygon(corners, PackedColorArray([first, first, last, last]))
