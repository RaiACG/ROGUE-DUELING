class_name Tossed
extends Node3D
## Something that is thrown up before the camera, turns in the air and comes to rest: the coin (coin_toss.gd) or a die
## (die_throw.gd). It is a child of the camera.

const METALS := preload("res://art/tossed/metals.webp")
## Its size on a narrow display, by the display's width over its height.
const NARROW := 0.85
const DEPTH := 6.0 # before the camera
const REST := Vector3(0, 0.42, -DEPTH)
const START_HEIGHT := -3.6
const PEAK := 1.0 # how far above its rest it flies
const FLIGHT_TIME := 1.45
const FLASH := 0.24
const PUNCH := 1.18
const PUNCH_TIME := 0.22
const LEAVE_TIME := 0.22
## Those of an effect are smaller, for the board matters, and share the width: the room of each at full size, and the most
## that all may take.
const SMALLER := 0.72
const ROOM := 2.3
const MOST_ROOM := 5.0

var flight_time := FLIGHT_TIME
var _look := ShaderMaterial.new()
var _piece := MeshInstance3D.new()
var _size := Vector3.ONE
var _rest := REST


func _init(mesh: Mesh, shader: Shader) -> void:
	_look.shader = shader
	_look.set_shader_parameter("metals", METALS)
	_look.set_shader_parameter("flash", 0.0)
	_piece.mesh = mesh
	_piece.material_override = _look
	_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_piece)


## Gives it its place as number `index` of `count` that are thrown together.
func stand(index: int, count: int) -> void:
	var share := minf(SMALLER, MOST_ROOM / (ROOM * count))
	_size = Vector3.ONE * share
	_rest.x = (index - (count - 1) / 2.0) * ROOM * share


func _ready() -> void:
	var view := get_viewport().get_visible_rect().size
	var fits := minf(1.0, view.x / view.y * NARROW)
	_size *= fits
	_rest.x *= fits
	scale = _size
	position = Vector3(_rest.x, START_HEIGHT, _rest.z)


## Flies and comes to rest with `side` to the player.
func fly(side: int) -> void:
	var tween := create_tween().set_parallel()
	tween.tween_method(_turn.bind(side), 1.0, 0.0, flight_time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(_rise, 0.0, 1.0, flight_time)
	await tween.finished
	_look.set_shader_parameter("flash", FLASH)
	var landing := create_tween().set_parallel()
	landing.tween_property(_look, "shader_parameter/flash", 0.0, PUNCH_TIME * 1.6)
	landing.tween_property(self, "scale", _size, PUNCH_TIME).from(_size * PUNCH).set_ease(Tween.EASE_OUT)


func leave() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", _size * 0.01, LEAVE_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tween.tween_callback(queue_free)


## Turns the piece: `left` is the share of its turning that is still to come.
func _turn(_left: float, _side: int) -> void:
	pass


func _rise(share: float) -> void:
	var height := lerpf(START_HEIGHT, _rest.y, 1.0 - pow(1.0 - share, 3.0)) + PEAK * sin(share * PI) * share
	position = Vector3(_rest.x, height, _rest.z)
