class_name Badges
## The game's small round badges, photographed side by side in one picture (tools/godot/badge_art.py).

const PICTURE := preload("res://art/badges/badges.webp")
const LEVEL := 0
const RANK := 1
const COIN := 2
const GEM := 3
const DISC := 4
const SIDE := 160.0 # of a badge in the picture
const ROUND := 0.97 # how much of its place a badge fills


## Where a badge lies in the picture.
static func region(badge: int) -> Rect2:
	return Rect2(badge * SIDE, 0, SIDE, SIDE)


## A badge for a place of the interface.
static func icon(badge: int, place: Rect2) -> TextureRect:
	var part := AtlasTexture.new()
	part.atlas = PICTURE
	part.region = region(badge)
	var rect := TextureRect.new()
	rect.texture = part
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = place.position
	rect.size = place.size
	return rect
