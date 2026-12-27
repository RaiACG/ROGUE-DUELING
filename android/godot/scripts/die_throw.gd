class_name DieThrow
extends Tossed
## A die for the effects of cards, with gold pips. It lands a little turned, so that three of its sides are seen.

const SHADER := preload("res://shaders/die.gdshader")
const EDGE := 1.15
const PARTS := 16 # of each edge, for its round corners
## The way each number looks out of the die; opposite sides add up to seven.
const SIDES: Array[Vector3] = [
	Vector3.UP, Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN,
]
## How it lies to the camera at the end, and its turns on the way there.
const REST_TILT := Vector2(0.42, -0.5)
const TURNS := Vector3(3.0, 2.0, 1.0)


func _init() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * EDGE
	mesh.subdivide_width = PARTS
	mesh.subdivide_height = PARTS
	mesh.subdivide_depth = PARTS
	super(mesh, SHADER)
	_look.set_shader_parameter("edge", EDGE)


## `side`: the number it shows.
func _turn(left: float, side: int) -> void:
	var way := SIDES[clampi(side, 1, SIDES.size()) - 1]
	var to_front := Basis(Quaternion(way, Vector3.BACK)) if way != Vector3.FORWARD else Basis(Vector3.UP, PI)
	var tilt := Basis(Vector3.RIGHT, REST_TILT.x) * Basis(Vector3.UP, REST_TILT.y)
	var spin := Basis.from_euler(TURNS * TAU * left)
	_piece.basis = spin * tilt * to_front
