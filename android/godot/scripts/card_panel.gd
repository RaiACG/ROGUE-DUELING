class_name CardPanel
extends CutPanel
## The panel that says what a tapped card does, at the side of the duel: its picture and what there is to read about it.

const WIDTH := 244.0
## On an upright display it lies across: at most this wide, and this high.
const LYING := Vector2(480, 188)
const INSET := 12.0
const PICTURE := 146.0 # its width
const LYING_PICTURE := 112.0


## `info`: as Hud.card_text() gives it.
func _init(hud: Hud, info: Dictionary, room: Vector2, lying: bool) -> void:
	super(Color(Hud.BLUE, 0.8), 14.0)
	size = room
	var width := LYING_PICTURE if lying else PICTURE
	var picture := hud.large_card(int(info.code), width)
	picture.position = Vector2(INSET, INSET) if lying else Vector2((size.x - width) / 2, INSET)
	add_child(picture)
	var corner := Vector2(width + INSET * 2, INSET) if lying else Vector2(INSET, picture.size.y + INSET * 2)
	var reading := CardReading.new(hud, Rect2(corner, size - corner - Vector2(INSET, INSET / 2)), CardReading.SMALL)
	add_child(reading)
	reading.fill(info)
