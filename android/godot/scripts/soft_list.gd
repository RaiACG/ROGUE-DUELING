class_name SoftList
extends ScrollContainer
## A list that scrolls up and down and melts away at an end where more of it is waiting, instead of being cut off there.

## The height over which it melts away.
const MELT := 26.0


func _init(place: Rect2) -> void:
	position = place.position
	size = place.size
	scroll_deadzone = int(Hud.TAP_SLOP)
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	vertical_scroll_mode = SCROLL_MODE_SHOW_NEVER
	# What _draw() paints is not shown: it only says how much of the list can be seen where.
	clip_children = CLIP_CHILDREN_ONLY
	var bar := get_v_scroll_bar()
	bar.value_changed.connect(func(_value: float) -> void: queue_redraw())
	bar.changed.connect(queue_redraw)


func _draw() -> void:
	var bar := get_v_scroll_bar()
	var melt := minf(MELT, size.y / 2)
	var above := clampf(bar.value / melt, 0.0, 1.0)
	var below := clampf((bar.max_value - bar.page - bar.value) / melt, 0.0, 1.0)
	_band(0.0, melt, 1.0 - above, 1.0)
	_band(melt, size.y - melt, 1.0, 1.0)
	_band(size.y - melt, size.y, 1.0, 1.0 - below)


func _band(top: float, bottom: float, seen_above: float, seen_below: float) -> void:
	if bottom <= top:
		return
	var corners := PackedVector2Array([Vector2(0, top), Vector2(size.x, top), Vector2(size.x, bottom), Vector2(0, bottom)])
	var above := Color(1, 1, 1, seen_above)
	var below := Color(1, 1, 1, seen_below)
	draw_polygon(corners, PackedColorArray([above, above, below, below]))
