class_name TurningCard
extends TextureRect
## A card that turns from its back to its face in space (turning_card.gdshader).

const LOOK := preload("res://shaders/turning_card.gdshader")

var _look := ShaderMaterial.new()


func _init(cards: CardArt, room: Vector2) -> void:
	texture = cards.back
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	size = room
	pivot_offset = room / 2
	_look.shader = LOOK
	_look.set_shader_parameter("size", room)
	_look.set_shader_parameter("angle", 0.0) # a tween starts from a value that is there
	material = _look


## Adds the turn to `tween`; `begun` is the share of it that is over at the start.
func turn(tween: Tween, face: Texture2D, time: float, begun := 0.0) -> PropertyTweener:
	_look.set_shader_parameter("face", face)
	_look.set_shader_parameter("angle", PI * begun)
	return tween.tween_property(_look, "shader_parameter/angle", PI, time).set_trans(Tween.TRANS_SINE)


## Turns over in the place of `picture`, a card of its size, which appears at the end.
static func reveal(picture: Control, cards: CardArt, code: int, time: float, begun: float) -> void:
	var card := TurningCard.new(cards, picture.size)
	card.position = picture.position
	picture.add_sibling(card)
	picture.visible = false
	var tween := card.create_tween()
	card.turn(tween, cards.texture(code), time, begun).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		picture.visible = true
		card.queue_free())


## The same for a picture that may stand in a list, which must not be given another cell for it.
static func turn_over(picture: TextureRect, cards: CardArt, code: int, time: float) -> void:
	var card := TurningCard.new(cards, picture.size)
	picture.add_child(card)
	picture.self_modulate.a = 0.0
	var tween := card.create_tween()
	card.turn(tween, cards.texture(code), time).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		picture.self_modulate.a = 1.0
		card.queue_free())
