class_name SettingsPage
extends Control
## The settings in groups, one pane each: two beside each other on a wide display, one list on a tall one. Outside a duel the
## last pane leads to the player's own pictures and music.

signal tapped
signal changed(key: String)
## The page behind a tile of the last pane: "title", "cards" or "music".
signal asked(page: String)

const GROUPS := [
	["DUEL", ["speed", "scenes", "chains"]],
	["PICTURE", ["picture", "arena", "finishes"]],
	["SOUND", ["music", "volume"]],
]
## The tiles, as in home.gd.
const TILES := [
	["MENU ART", "Your pictures behind the title", 89631139, Vector3(0.78, 0.0, 1.4), Color(0.1, 0.55, 1.0), "title"],
	["CARD ART", "Your pictures on any card", 46986414, Vector3(0.72, 0.0, 1.35), Color(0.62, 0.22, 1.0), "cards"],
	["MUSIC", "Your songs in the duels", 74677422, Vector3(0.74, 0.16, 1.3), Color(1.0, 0.2, 0.24), "music"],
]
const GAP := Hud.MARGIN
const PADDING := 16.0
const HEADING := 38.0
const TALL_HEADING := 30.0
const MAX_ROW := 80.0
const MAX_BAR := 50.0
## The space between two bars.
const BETWEEN := 9.0
const NAME_SHARE := 0.29
const HEADROOM := 12.0
const TILES_HEIGHT := 84.0 # on a tall display

var _hud: Hud


func _init(hud: Hud, area: Rect2, during_duel: bool) -> void:
	_hud = hud
	mouse_filter = MOUSE_FILTER_IGNORE
	if area.size.y > area.size.x:
		_build_list(area, during_duel)
	else:
		_build_panes(area, during_duel)


func _build_panes(area: Rect2, during_duel: bool) -> void:
	var rows: int = GROUPS[0][1].size() + GROUPS[2][1].size()
	var row := minf((area.size.y - GAP - 2 * (HEADING + PADDING)) / rows, MAX_ROW)
	var width := (area.size.x - GAP) / 2
	var place := Rect2(area.position, Vector2(width, HEADING + PADDING + row * GROUPS[0][1].size()))
	for group: Array in GROUPS:
		if group == GROUPS[2]:
			place = Rect2(area.position + Vector2(0, place.size.y + GAP), Vector2(width, HEADING + PADDING + row * group[1].size()))
			if during_duel:
				place.size.x = area.size.x
		_add_pane(place, group, row)
		place.position.x += width + GAP
	if not during_duel:
		_add_tiles(place, true)


func _build_list(area: Rect2, during_duel: bool) -> void:
	var rows := Settings.CHOICES.size()
	var room := area.size.y - TALL_HEADING * GROUPS.size() - (0.0 if during_duel else TILES_HEIGHT + GAP)
	var row := minf(room / rows, MAX_ROW)
	var top := area.position.y
	for group: Array in GROUPS:
		_add_heading(self, group[0], Vector2(area.position.x, top))
		top += TALL_HEADING
		for key: String in group[1]:
			_add_row(self, key, Rect2(area.position.x, top, area.size.x, row))
			top += row
	if not during_duel:
		_add_tiles(Rect2(area.position.x, area.end.y - TILES_HEIGHT, area.size.x, TILES_HEIGHT), false)


func _add_pane(place: Rect2, group: Array, row: float) -> void:
	var pane := CutPanel.new(Color(Hud.BLUE, 0.5), 14.0)
	pane.position = place.position
	pane.size = place.size
	pane.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(pane)
	_add_heading(pane, group[0], Vector2(PADDING, 8))
	for i in group[1].size():
		_add_row(pane, group[1][i], Rect2(PADDING, HEADING + i * row, place.size.x - 2 * PADDING, row))


func _add_heading(parent: Control, text: String, at: Vector2) -> void:
	var heading := _hud.text_label(text, 18, Hud.GOLD)
	heading.add_theme_font_override("font", _hud.headline)
	heading.position = at
	parent.add_child(heading)


func _add_row(parent: Control, key: String, place: Rect2) -> void:
	var choice: Array = Settings.CHOICES[key]
	var high := minf(place.size.y - BETWEEN, MAX_BAR)
	var top := place.position.y + (place.size.y - high) / 2
	var label := _hud.text_label(choice[0], 16, Hud.BLUE.lightened(0.6))
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(place.position.x, top)
	label.size = Vector2(place.size.x * NAME_SHARE, high)
	parent.add_child(label)
	var values: Array = choice[1].map(func(option: Array) -> Variant: return option[1])
	var bar := ChoiceBar.new(choice[1].map(func(option: Array) -> String: return option[0]), values.find(Settings.value(key)))
	bar.position = Vector2(place.position.x + label.size.x, top)
	bar.size = Vector2(place.size.x - label.size.x, high)
	bar.chosen.connect(func(index: int) -> void:
		tapped.emit()
		Settings.change(key, values[index])
		changed.emit(key))
	parent.add_child(bar)


# Under each other with a line of their own where there is height for it, else beside each other with the title alone.
func _add_tiles(place: Rect2, stacked: bool) -> void:
	var count := TILES.size()
	var step := (place.size + Vector2.ONE * GAP) / Vector2(1 if stacked else count, count if stacked else 1)
	var longest := Vector2.ZERO
	for tile: Array in TILES:
		longest = longest.max(Vector2(tile[0].length(), tile[1].length()))
	for i in count:
		var entry: Array = TILES[i].duplicate()
		if not stacked:
			entry[1] = ""
		var tile := MenuTile.new(_hud, entry, HEADROOM, longest)
		tile.position = place.position + step * (Vector2.DOWN if stacked else Vector2.RIGHT) * i
		tile.size = step - Vector2.ONE * GAP
		tile.pressed.connect(tapped.emit)
		tile.pressed.connect(asked.emit.bind(TILES[i][5]))
		add_child(tile)
