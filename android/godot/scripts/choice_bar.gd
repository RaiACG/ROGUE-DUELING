class_name ChoiceBar
extends CutPanel
## Several values side by side in one pane; a golden slab lies under the chosen one and slides to the next.

signal chosen(index: int)

const CORNER := 9.0
const LETTERS := 16
const TEXT_ROOM := 0.86
const SLIDE_TIME := 0.22
const LINE_REACH := 0.26 # how far a dividing line reaches from the middle, as a share of the height
const QUIET := Color(0.72, 0.8, 0.92)

var _names: Array
var _at := 0
var _slab := CutPanel.new(Hud.GOLD, CORNER)
var _slide: Tween


func _init(names: Array, at: int) -> void:
	super(Hud.BLUE.darkened(0.45), CORNER)
	_names = names
	_at = at
	mouse_filter = MOUSE_FILTER_STOP
	_slab.show_behind_parent = true
	_slab.mouse_filter = MOUSE_FILTER_IGNORE
	_slab.fill = Hud.GOLD.darkened(0.8)
	_slab.fill_end = Hud.GOLD.darkened(0.55)
	add_child(_slab)
	resized.connect(_place_slab)
	ready.connect(_place_slab)


func _part(index: int) -> Rect2:
	var width := size.x / _names.size()
	return Rect2(index * width, 0, width, size.y)


func _place_slab() -> void:
	_slab.position = _part(_at).position
	_slab.size = _part(_at).size


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if event.pressed or not Rect2(Vector2.ZERO, size).has_point(event.position):
		return
	var index := mini(int(event.position.x / _part(0).size.x), _names.size() - 1)
	if index == _at:
		return
	_at = index
	queue_redraw()
	if _slide:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_slab, "position", _part(_at).position, SLIDE_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	chosen.emit(index)


func _draw() -> void:
	var font := get_theme_default_font()
	for i in _names.size():
		var part := _part(i)
		var wide := font.get_string_size(_names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, LETTERS).x
		var letters := int(LETTERS * minf(1.0, part.size.x * TEXT_ROOM / wide))
		var base := (size.y + font.get_ascent(letters) - font.get_descent(letters)) / 2
		draw_string(font, Vector2(part.position.x, base), _names[i], HORIZONTAL_ALIGNMENT_CENTER, part.size.x, letters,
				Color.WHITE if i == _at else QUIET)
		if i > 0 and i != _at and i - 1 != _at:
			var reach := Vector2(0, size.y * LINE_REACH)
			var middle := Vector2(part.position.x, size.y / 2)
			draw_line(middle - reach, middle + reach, Color(1, 1, 1, 0.14), 1.0)
