class_name MusicPage
extends Control
## The page of the player's own songs: for every piece a row with a picture, how many songs there are, and ways to add
## more or to go back to the game's own music.

signal add_asked(piece: String)
signal clear_asked(piece: String)

const GAP := Hud.MARGIN
const MOST_WIDTH := 760.0
const ROW := 88.0
const INSET := 12.0 # of what stands in a row
## The card behind each piece: Blue-Eyes, Dark Magician, The Winged Dragon of Ra, Obelisk, Skull Servant.
const ARTS := {"menu": 89631139, "duel": 46986414, "boss": 10000010, "win": 10000000, "lose": 32274490}
const WORDS_HEIGHT := 64.0
const NAME_SIZE := 20
const COUNT_SIZE := 13
const BUTTON := Vector2(104, 46)
const HELP := "Your own songs in place of the game's music. Several take turns. MP3 files work best."


func _init(hud: Hud, area: Rect2) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var width := minf(area.size.x, MOST_WIDTH)
	var room := Rect2(area.get_center().x - width / 2, area.position.y, width, area.size.y)
	var words := _words(hud, HELP, COUNT_SIZE + 2, Rect2(room.position, Vector2(width, WORDS_HEIGHT)))
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(width, 0)
	# In one line it was wider; the label learns of the break only once it is on the page.
	words.ready.connect(words.set_deferred.bind("size", Vector2(width, WORDS_HEIGHT)))
	var row := minf((room.size.y - WORDS_HEIGHT) / OwnMusic.PIECES.size(), ROW + GAP)
	var top := room.position.y + WORDS_HEIGHT
	for piece: String in OwnMusic.PIECES:
		_add_row(hud, piece, Rect2(room.position.x, top, width, row - GAP))
		top += row


func _add_row(hud: Hud, piece: String, place: Rect2) -> void:
	var count := OwnMusic.songs(piece).size()
	var pane := CutPanel.new(Color(Hud.GOLD if count else Hud.BLUE, 0.7), INSET)
	pane.position = place.position
	pane.size = place.size
	add_child(pane)
	var narrow := place.size.x < MOST_WIDTH * 0.7
	var picture := Portrait.new(hud, ARTS[piece], 0.0, INSET)
	picture.position = place.position
	picture.size = Vector2.ONE * place.size.y
	add_child(picture)
	var left := picture.position.x + picture.size.x + INSET
	var add := Rect2(place.end.x - INSET - BUTTON.x, place.get_center().y - BUTTON.y / 2, BUTTON.x, BUTTON.y)
	var first := add.position.x
	if count:
		# On a narrow display both buttons share the height.
		var beside := Rect2(add.position - Vector2(BUTTON.x + GAP, 0), BUTTON)
		if narrow:
			var half := (place.size.y - INSET * 1.5) / 2
			add = Rect2(add.position.x, place.position.y + INSET / 2, BUTTON.x, half)
			beside = Rect2(add.position.x, add.end.y + INSET / 2, BUTTON.x, half)
		_button("REMOVE", Hud.RED, beside, clear_asked.emit.bind(piece))
		first = minf(first, beside.position.x)
	_button("ADD", Hud.GOLD, add, add_asked.emit.bind(piece))
	var half_height := place.size.y / 2
	var room := Vector2(first - left - GAP, half_height)
	var name_line := _words(hud, OwnMusic.PIECES[piece], NAME_SIZE, Rect2(Vector2(left, place.position.y + 6), room))
	name_line.add_theme_font_override("font", hud.headline)
	var state := "Game music" if count == 0 else "1 song of yours" if count == 1 else "%d songs of yours" % count
	var line := _words(hud, state, COUNT_SIZE, Rect2(Vector2(left, place.position.y + half_height - 4), room))
	line.modulate = Hud.GOLD if count else Color(1, 1, 1, 0.6)


func _words(hud: Hud, text: String, letters: int, place: Rect2) -> Label:
	var label := hud.text_label(text, letters)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = place.position
	label.size = place.size
	add_child(label)
	return label


func _button(text: String, color: Color, place: Rect2, action: Callable) -> void:
	var button := CutButton.new(text, color)
	button.position = place.position
	button.size = place.size
	button.pressed.connect(action)
	add_child(button)
