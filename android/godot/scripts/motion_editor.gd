class_name MotionEditor
extends Control
## The page where the player makes a card's artwork move: the artwork, large and already moving, and three tools for a
## finger. A swipe along a part makes it sway, a tap makes a place shine, and a swipe over a part holds it still. Every
## change is seen and kept at once (card_motion.gd).

signal tapped
## The card looks different now.
signal changed
signal finished

const GAP := Hud.MARGIN
const BUTTON := 50.0
const HINT_HEIGHT := 60.0
const PICTURE_SHARE := 0.58
const TOOLS := {MotionMaker.SWAY: "SWAY", MotionMaker.GLOW: "GLOW", MotionMaker.HOLD: "HOLD STILL"}
const HINTS := {
	MotionMaker.SWAY: "Swipe along hair, a cape or an arm, from root to tip.",
	MotionMaker.GLOW: "Tap eyes, a gem or a flame to make it shine.",
	MotionMaker.HOLD: "Swipe over a face or anything that should not move.",
}
const REMOVE_HINT := "Tap a line to take it away."
const COLORS := {
	MotionMaker.SWAY: Hud.GOLD, MotionMaker.GLOW: Color(0.75, 0.95, 1.0), MotionMaker.HOLD: Color(0.35, 0.7, 1.0),
}
## The shader shows the artwork a little larger than its window (MARGIN in finish.gdshaderinc).
const MARGIN := 0.92
## In points on the display: how near a tap is to a line, how long a swipe is at least, and between its points.
const NEAR := 20.0
const LEAST_SWIPE := 26.0
const STEP := 5.0
const LINE_WIDTH := 4.0
const EDGE_WIDTH := 8.0
const EDGE := Color(0, 0, 0, 0.55)
const TIP := 13.0
const ROOT := 6.0
const HOLD_WIDTH := 24.0
const HOLD_SHADE := 0.4
## The lines step back once the finger is off, so that the movement is seen.
const RESTING := 0.22
const REST_TIME := 0.9
const REST_DELAY := 0.8
## A picture's lines are kept as shares of it, so its shape is all that counts here.
const SCAN_SIZE := Vector2(813, 1185)

var _hud: Hud
var _code: int
var _size: Vector2
var _outline: Image
var _look: ShaderMaterial
var _window: Rect2
var _view: Control
var _hint: Label
var _lines := []
var _strength := CardMotion.FIRST_STRENGTH
# The lines before each change, the last one at the end.
var _before := []
var _tool := MotionMaker.SWAY
var _drawn := PackedVector2Array()
var _tool_buttons := {}
var _strength_button: CutButton
var _work := -1
var _is_stale := false # the lines changed while the last movement was still being made
var _resting: Tween


func _init(hud: Hud, code: int, area: Rect2) -> void:
	_hud = hud
	_code = code
	mouse_filter = MOUSE_FILTER_IGNORE
	_read_picture()
	var foot := HINT_HEIGHT + 3 * (BUTTON + GAP)
	var room := area.grow_side(SIDE_BOTTOM, -foot)
	var controls := area.grow_side(SIDE_TOP, foot - area.size.y)
	if area.size.x > area.size.y:
		room = Rect2(area.position, area.size * Vector2(PICTURE_SHARE, 1))
		controls = Rect2(room.end.x + GAP, area.get_center().y - foot / 2, area.end.x - room.end.x - GAP, foot)
	_add_view(room)
	_add_controls(controls)
	_choose(_tool)


func _ready() -> void:
	var motion := CardMotion.of(_code)
	if motion:
		_lines = motion.lines.duplicate(true)
		_strength = motion.strength
		_rest()
	elif _outline:
		_find.call_deferred(false)


func _exit_tree() -> void:
	if _work >= 0:
		WorkerThreadPool.wait_for_task_completion(_work)


# The picture's shape, and who is in it where that is known.
func _read_picture() -> void:
	var own := CardPictures.of(_code)
	if own:
		_size = Image.load_from_file(own.file).get_size()
		_outline = Image.load_from_file(own.outline) if own.outline else null
	else:
		_size = Finish.CUT_WINDOW.size * SCAN_SIZE
		_outline = CardArt.figure(_code).get_image() if CardArt.has_figure(_code) else null


# The card, so large that its artwork fills the room; the rest of it is cut off.
func _add_view(room: Rect2) -> void:
	var own := CardPictures.of(_code)
	_window = CardPictures.window(own) if own else CardPictures.WIDE_WINDOW if CardFacts.is_wide(_code) else CardPictures.WINDOW
	var shape := _window.size * SCAN_SIZE
	var shown := shape * minf(room.size.x / shape.x, room.size.y / shape.y)
	_view = Control.new()
	_view.size = shown
	_view.position = room.get_center() - shown / 2
	_view.clip_contents = true
	_view.gui_input.connect(_on_touched)
	var frame := CutPanel.new(Hud.GOLD, 0.0)
	frame.position = _view.position - Vector2.ONE * 2
	frame.size = shown + Vector2.ONE * 4
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	add_child(_view)
	var card := _hud.card_picture(_code)
	card.size = shown / _window.size
	card.position = -_window.position * card.size
	_look = ShaderMaterial.new()
	_look.shader = Finish.FLAT
	card.material = _look
	_view.add_child(card)
	_dress()
	_hud.art.changed.connect(func(code: int) -> void:
		if code == _code:
			_dress.call_deferred())
	var lines := Control.new()
	lines.name = "Lines"
	lines.size = shown
	lines.mouse_filter = MOUSE_FILTER_IGNORE
	lines.draw.connect(_draw_lines.bind(lines))
	_view.add_child(lines)


# Here the artwork moves whatever finish the card has.
func _dress() -> void:
	Finish.dress(_look, _code)
	Finish.show_art(_look, _code)


func _add_controls(area: Rect2) -> void:
	_hint = _hud.text_label("", 15, Color(1, 1, 1, 0.85))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.position = area.position
	_hint.size = Vector2(area.size.x, HINT_HEIGHT)
	add_child(_hint)
	var rows := [
		TOOLS.keys().map(func(kind: String) -> Array: return [TOOLS[kind], _choose.bind(kind)]),
		[["UNDO", _undo], ["START OVER", _change.bind([])]],
		[["STRENGTH", _strengthen], ["DONE", _finish]],
	]
	if _outline:
		rows[1].insert(1, ["FIND FOR ME", _find])
	for y in rows.size():
		var row: Array = rows[y]
		var width := (area.size.x - GAP * (row.size() - 1)) / row.size()
		var letters := RunScreen.letters_for(row.map(func(what: Array) -> Dictionary: return {"label": what[0]}), width)
		for x in row.size():
			var top := area.position.y + HINT_HEIGHT + GAP + y * (BUTTON + GAP)
			var place := Rect2(area.position.x + x * (width + GAP), top, width, BUTTON)
			var what := {"label": row[x][0], "primary": row[x][0] == "DONE"}
			var button := RunScreen.make_button(what, Hud.BLUE, place, row[x][1], letters)
			button.pressed.connect(tapped.emit)
			add_child(button)
			if y == 0:
				_tool_buttons[TOOLS.keys()[x]] = button
			elif row[x][0] == "STRENGTH":
				_strength_button = button
	_strength_button.caption = _strength


func _choose(kind: String) -> void:
	_tool = kind
	for other: String in _tool_buttons:
		var button: CutButton = _tool_buttons[other]
		button.primary = other == kind
		if other != kind:
			button.face = null
	_say_hint()


func _say_hint() -> void:
	_hint.text = "%s\n%s" % [HINTS[_tool], REMOVE_HINT if _lines else ""]


# --- the finger ---


func _on_touched(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drawn = PackedVector2Array([event.position])
			_wake()
		elif _drawn:
			_let_go()
	elif event is InputEventMouseMotion and _drawn:
		var place: Vector2 = event.position.clamp(Vector2.ZERO, _view.size)
		if place.distance_to(_drawn[-1]) >= STEP:
			_drawn.append(place)
			_redraw()


func _let_go() -> void:
	var swipe := _drawn
	_drawn = PackedVector2Array()
	var length := 0.0
	for i in swipe.size() - 1:
		length += swipe[i].distance_to(swipe[i + 1])
	if length < LEAST_SWIPE:
		_tap(swipe[0])
	elif _tool == MotionMaker.GLOW:
		_add([swipe[-1]])
	else:
		_add(MotionMaker.thinned(Array(swipe)))
	_redraw()
	_rest()


# Takes the line under the finger away, or else puts something there.
func _tap(place: Vector2) -> void:
	for i in range(_lines.size() - 1, -1, -1):
		if _distance(_lines[i].points.map(_to_view), place) < NEAR:
			var left := _lines.duplicate()
			left.remove_at(i)
			_change(left)
			return
	if _tool != MotionMaker.SWAY:
		_add([place])


func _add(places: Array) -> void:
	_change(_lines + [{"kind": _tool, "points": places.map(_to_picture)}])


static func _distance(line: Array, place: Vector2) -> float:
	var least: float = line[0].distance_to(place)
	for i in line.size() - 1:
		least = minf(least, place.distance_to(Geometry2D.get_closest_point_to_segment(place, line[i], line[i + 1])))
	return least


func _to_picture(place: Vector2) -> Vector2:
	var whole := CardMotion.window(_code, _size)
	var at := Vector2(0.5, 0.5) + (place / _view.size - Vector2(0.5, 0.5)) * MARGIN
	return (_window.position + at * _window.size - whole.position) / whole.size


func _to_view(point: Vector2) -> Vector2:
	var whole := CardMotion.window(_code, _size)
	var at := (whole.position + point * whole.size - _window.position) / _window.size
	return (Vector2(0.5, 0.5) + (at - Vector2(0.5, 0.5)) / MARGIN) * _view.size


# --- the lines ---


func _change(lines: Array) -> void:
	_before.append(_lines)
	_lines = lines
	_renew()


func _undo() -> void:
	if _before:
		_lines = _before.pop_back()
		_renew()


## `kept`: whether the lines before can come back.
func _find(kept := true) -> void:
	# What shines and what is held still stays.
	var others := _lines.filter(func(line: Dictionary) -> bool: return line.kind != MotionMaker.SWAY)
	var found := MotionMaker.guess(_outline) + others
	if kept:
		_change(found)
	else:
		_lines = found
		_renew()


func _strengthen() -> void:
	var names := CardMotion.STRENGTHS.keys()
	_strength = names[(names.find(_strength) + 1) % names.size()]
	_strength_button.caption = _strength
	_renew()


func _renew() -> void:
	_say_hint()
	_wake()
	_rest()
	_redraw()
	if _work >= 0:
		_is_stale = true
	elif _lines:
		_work = WorkerThreadPool.add_task(_make.bind(_lines.duplicate(true), _strength))
	else:
		CardMotion.forget(_code)
		_dress()


# On a worker thread: it takes a moment, and the picture must go on moving.
func _make(lines: Array, strength: String) -> void:
	_take.call_deferred({
		"lines": lines, "strength": strength, "size": _size, "movement": MotionMaker.movement(lines, _size),
	})


func _take(motion: Dictionary) -> void:
	WorkerThreadPool.wait_for_task_completion(_work)
	_work = -1
	if _is_stale:
		_is_stale = false
		_renew()
		return
	CardMotion.keep(_code, motion)
	Finish.make_royal(_code)
	_dress()


func _finish() -> void:
	changed.emit()
	finished.emit()


# --- how they are drawn ---


func _redraw() -> void:
	_view.get_node("Lines").queue_redraw()


func _wake() -> void:
	if _resting:
		_resting.kill()
	_view.get_node("Lines").modulate.a = 1.0


func _rest() -> void:
	if not is_inside_tree():
		return
	_wake()
	_resting = create_tween()
	_resting.tween_property(_view.get_node("Lines"), "modulate:a", RESTING, REST_TIME).set_delay(REST_DELAY)


func _draw_lines(on: Control) -> void:
	for line: Dictionary in _lines:
		_draw_line(on, line.kind, PackedVector2Array(line.points.map(_to_view)))
	if _drawn:
		_draw_line(on, _tool, _drawn)


func _draw_line(on: Control, kind: String, line: PackedVector2Array) -> void:
	var color: Color = COLORS[kind]
	if kind == MotionMaker.GLOW:
		on.draw_circle(line[-1], TIP, EDGE)
		on.draw_arc(line[-1], TIP, 0, TAU, 32, color, LINE_WIDTH, true)
	elif kind == MotionMaker.HOLD:
		if line.size() > 1:
			on.draw_polyline(line, Color(color, HOLD_SHADE), HOLD_WIDTH, true)
		for end in [line[0], line[-1]]:
			on.draw_circle(end, HOLD_WIDTH / 2, Color(color, HOLD_SHADE))
	else:
		_draw_arrow(on, line, EDGE, EDGE_WIDTH, TIP + EDGE_WIDTH / 2)
		_draw_arrow(on, line, color, LINE_WIDTH, TIP)


# A ring where the part is attached, a point at its tip.
static func _draw_arrow(on: Control, line: PackedVector2Array, color: Color, width: float, tip: float) -> void:
	on.draw_circle(line[0], ROOT + width / 2, color)
	if line.size() < 2:
		return
	on.draw_polyline(line, color, width, true)
	var way := (line[-1] - line[-2]).normalized()
	var foot := line[-1] - way * tip * 0.5
	var side := way.orthogonal() * tip * 0.7
	on.draw_colored_polygon(PackedVector2Array([foot + way * tip, foot + side, foot - side]), color)
