class_name Figure
extends Control
## A duelist drawn without a background, standing on the floor of the room this fills, with the face in its middle. The
## statics find the face or the whole figure in a picture, for places that show it in another shape.

const LOOK := preload("res://shaders/framed.gdshader")
const RIM_LIGHT := 0.75
## A figure may be this much larger than fits the room; what it holds out to the sides is then cut off.
const GROWN := 1.55
## In a room taller than this, by its width, it may grow with the height, instead of standing low in empty light.
const TALL := 1.6
## In a room wider than this, by its height, it grows as well: there head and shoulders say more than a small figure.
const LOW := 2.5
const HEADROOM := 0.06 # of the room
const FACE_HEIGHT := 0.32 # in a room the figure is too tall for
const BUST := 0.46 # head and shoulders, by the figure's height
const FACED := 0.85 # how far a window moves from the figure's middle to its face
const USUAL_FACE := Vector2(0.5, 0.24) # in the figure, for a picture that is not in the list
const WHOLE := Vector4(0, 0, 1, 1)
## Where the face is, as shares of the picture.
const FACES := {
	"5ds01": Vector2(0.57, 0.3), "5ds02": Vector2(0.36, 0.21), "5ds03": Vector2(0.49, 0.4),
	"5ds04": Vector2(0.71, 0.23), "5ds05": Vector2(0.4, 0.24), "5ds06": Vector2(0.58, 0.29),
	"5ds08": Vector2(0.32, 0.42), "5ds09": Vector2(0.59, 0.3), "5ds10": Vector2(0.58, 0.23),
	"5ds11": Vector2(0.51, 0.11), "5ds15": Vector2(0.61, 0.35), "5ds16": Vector2(0.64, 0.21),
	"5ds17": Vector2(0.63, 0.23), "5ds40": Vector2(0.65, 0.24), "anubis": Vector2(0.53, 0.31),
	"arcv01": Vector2(0.51, 0.35), "arcv02": Vector2(0.59, 0.3), "arcv03": Vector2(0.56, 0.25),
	"arcv04": Vector2(0.54, 0.2), "arcv05": Vector2(0.42, 0.34), "arcv06": Vector2(0.51, 0.39),
	"arcv07": Vector2(0.42, 0.39), "arcv08": Vector2(0.5, 0.22), "arcv09": Vector2(0.51, 0.31),
	"arcv10": Vector2(0.72, 0.24), "arcv11": Vector2(0.63, 0.26), "arcv12": Vector2(0.61, 0.42),
	"arcv13": Vector2(0.35, 0.38), "arcv14": Vector2(0.66, 0.27), "copycat-portrait": Vector2(0.55, 0.33),
	"dartz": Vector2(0.51, 0.22), "dm01": Vector2(0.65, 0.34), "dm02": Vector2(0.49, 0.24),
	"dm03": Vector2(0.54, 0.31), "dm04": Vector2(0.59, 0.31), "dm05": Vector2(0.48, 0.29), "dm06": Vector2(0.54, 0.45),
	"dm07": Vector2(0.51, 0.36), "dm08": Vector2(0.42, 0.42), "dm09": Vector2(0.51, 0.49), "dm10": Vector2(0.68, 0.4),
	"dm11": Vector2(0.6, 0.28), "dm12": Vector2(0.51, 0.29), "dm13": Vector2(0.56, 0.29), "dm14": Vector2(0.45, 0.18),
	"dm15": Vector2(0.49, 0.31), "dm16": Vector2(0.62, 0.31), "dm17": Vector2(0.51, 0.38), "dm19": Vector2(0.38, 0.18),
	"dm22": Vector2(0.51, 0.34), "dm23": Vector2(0.48, 0.55), "dm24": Vector2(0.42, 0.18), "dm29": Vector2(0.56, 0.34),
	"dm31": Vector2(0.45, 0.15), "dm34": Vector2(0.54, 0.29), "dm40": Vector2(0.48, 0.34), "dm47": Vector2(0.58, 0.27),
	"dm48": Vector2(0.49, 0.32), "dm53": Vector2(0.54, 0.32), "dsod15": Vector2(0.51, 0.34),
	"dueling-engine-portrait": Vector2(0.5, 0.21), "gx01": Vector2(0.67, 0.38), "gx02": Vector2(0.68, 0.21),
	"gx03": Vector2(0.43, 0.26), "gx04": Vector2(0.67, 0.37), "gx05": Vector2(0.61, 0.36), "gx06": Vector2(0.21, 0.21),
	"gx07": Vector2(0.42, 0.22), "gx09": Vector2(0.48, 0.41), "gx10": Vector2(0.36, 0.21), "gx12": Vector2(0.62, 0.46),
	"gx13": Vector2(0.45, 0.22), "gx14": Vector2(0.51, 0.26), "gx55": Vector2(0.55, 0.38),
	"panik": Vector2(0.49, 0.23), "rafael": Vector2(0.47, 0.3), "shadi": Vector2(0.47, 0.33),
	"shopkeeper": Vector2(0.6, 0.36), "vrains01": Vector2(0.62, 0.47), "vrains02": Vector2(0.44, 0.28),
	"vrains03": Vector2(0.39, 0.24), "vrains04": Vector2(0.49, 0.34), "vrains05": Vector2(0.75, 0.32),
	"vrains06": Vector2(0.62, 0.24), "vrains08": Vector2(0.38, 0.3), "vrains09": Vector2(0.67, 0.27),
	"zexal01": Vector2(0.67, 0.52), "zexal04": Vector2(0.53, 0.24), "zexal05": Vector2(0.53, 0.27),
	"zexal06": Vector2(0.53, 0.33), "zexal07": Vector2(0.42, 0.35), "zexal09": Vector2(0.33, 0.31),
	"zexal10": Vector2(0.68, 0.23), "zexal11": Vector2(0.45, 0.27), "zexal12": Vector2(0.35, 0.41),
	"zexal16": Vector2(0.62, 0.5), "zexal17": Vector2(0.22, 0.29), "zexal18": Vector2(0.31, 0.27),
	"zexal19": Vector2(0.31, 0.25), "zexal20": Vector2(0.78, 0.27), "zexal22": Vector2(0.74, 0.53),
	"zexal23": Vector2(0.49, 0.4), "zexal24": Vector2(0.49, 0.34),
}

var _file: String
var _texture: Texture2D


func _init(file: String, light: Color) -> void:
	_file = file
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	material = ShaderMaterial.new()
	material.shader = LOOK
	material.set_shader_parameter("rim", Color(light.lightened(0.5), RIM_LIGHT))
	resized.connect(queue_redraw)
	PictureBook.fetch(file, _take)


func _take(texture: Texture2D) -> void:
	_texture = texture
	var drawn := PictureBook.drawn(texture)
	var height := texture.get_size().y
	material.set_shader_parameter("body", Vector2(drawn.position.y, drawn.end.y) / height)
	queue_redraw()


func _draw() -> void:
	if not _texture or not size.x:
		return
	var drawn := PictureBook.drawn(_texture)
	var fits := size / drawn.size
	var grown := GROWN * maxf(1.0, maxf(size.y / size.x / TALL, size.x / size.y / LOW))
	var large := minf(minf(fits.x, fits.y) * grown, maxf(fits.x, fits.y * (1.0 - HEADROOM)))
	var room := drawn.size * large
	var face := (_face(_texture, _file) - drawn.position) * large
	var place := Vector2((size.x - room.x) / 2, size.y - room.y)
	if room.x > size.x:
		place.x = clampf(size.x / 2 - face.x, size.x - room.x, 0.0)
	if room.y > size.y:
		place.y = clampf(size.y * FACE_HEIGHT - face.y, size.y - room.y, 0.0)
	draw_texture_rect_region(_texture, Rect2(place, room), drawn)


# In the picture's own pixels.
static func _face(texture: Texture2D, file: String) -> Vector2:
	var known: Variant = FACES.get(file.get_file().get_basename())
	if known != null:
		return known * texture.get_size()
	var drawn := PictureBook.drawn(texture)
	return drawn.position + drawn.size * USUAL_FACE


## The part of the picture with head and shoulders, `shape` times as wide as high. The player's own picture is cut out as
## they want it and stays whole.
static func bust(texture: Texture2D, file: String, shape := 1.0) -> Vector4:
	if OwnLook.is_own(file):
		return WHOLE
	var height := PictureBook.drawn(texture).size.y * BUST
	return _window(texture, Rect2(_face(texture, file) - Vector2(height * shape, height) / 2, Vector2(height * shape, height)))


## A square part of the picture with the figure's whole height, whose feet are at its lower edge. It may reach over the
## picture's sides.
static func full(texture: Texture2D, file: String) -> Vector4:
	if OwnLook.is_own(file):
		return WHOLE
	var drawn := PictureBook.drawn(texture)
	var middle := lerpf(drawn.get_center().x, _face(texture, file).x, FACED)
	var all := texture.get_size()
	return Vector4((middle - drawn.size.y / 2) / all.x, drawn.position.y / all.y, drawn.size.y / all.x, drawn.size.y / all.y)


# As shares of the picture, moved inside it.
static func _window(texture: Texture2D, part: Rect2) -> Vector4:
	var all := texture.get_size()
	var room := part.size.min(all)
	var place := part.position.clamp(Vector2.ZERO, all - room) / all
	return Vector4(place.x, place.y, room.x / all.x, room.y / all.y)
