class_name CoinToss
extends Tossed
## A gold coin. The one that decides who begins has a duelist on each side; the one of a card's effect a star, which is
## heads, and a crescent.

const SHADER := preload("res://shaders/coin.gdshader")
const RELIEF := preload("res://art/tossed/coin.webp")
const HEADS := 0
const TAILS := 1
const RADIUS := 0.92
const THICKNESS := 0.13
const SEGMENTS := 72
const TURNS := 6
## Its spin is never quite straight.
const LEAN := 0.22


## `fighters`: the player and the CPU, each with an ace or a picture; none for the coin of an effect.
func _init(hud: Hud, fighters: Array) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = RADIUS
	mesh.bottom_radius = RADIUS
	mesh.height = THICKNESS
	mesh.radial_segments = SEGMENTS
	mesh.rings = 1
	super(mesh, SHADER)
	_look.set_shader_parameter("radius", RADIUS)
	_look.set_shader_parameter("sides", RELIEF)
	_look.set_shader_parameter("struck", float(fighters.is_empty()))
	for i in fighters.size():
		var side := "near" if i == 0 else "far"
		var fighter: Dictionary = fighters[i]
		if fighter.has("picture"):
			PictureBook.fetch(fighter.picture, func(picture: Texture2D) -> void:
				_look.set_shader_parameter(side, picture)
				_look.set_shader_parameter(side + "_window", Figure.bust(picture, fighter.picture)))
		else:
			_look.set_shader_parameter(side, hud.art.portrait(int(fighter.ace)))
			_look.set_shader_parameter(side + "_window", Hud.portrait_uniform(int(fighter.ace)))


func _turn(left: float, side: int) -> void:
	var angle := left * TAU * TURNS
	# Upright, its top looks at the camera; half a turn more shows the bottom.
	_piece.basis = Basis(Vector3.BACK, LEAN * sin(angle * 0.5)) * Basis(Vector3.RIGHT, PI / 2 + PI * side - angle)
