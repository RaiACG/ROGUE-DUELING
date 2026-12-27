class_name AimLine
extends MeshInstance3D
## The arrow of light that leaps over the table from an attacking monster to its target. It stays until the blow falls or
## the attack is stopped, so that it is clear what a response is asked for.

const SHADER := preload("res://shaders/aim.gdshader")
const WIDTH := 1.35 # of its head, with the light around it
const HEIGHT := 0.3 # above the table where it begins and ends
const ARCH := 0.16 # how high it leaps, by its length
const PIECES := 28
const SHOOT_TIME := 0.26
const FADE_TIME := 0.15

var _look := ShaderMaterial.new()


func _init(from: Vector3, to: Vector3, color: Color, camera: Vector3) -> void:
	mesh = _arched(from, to, camera)
	_look.shader = SHADER
	_look.set_shader_parameter("tint", color)
	_look.set_shader_parameter("span", from.distance_to(to) / WIDTH)
	_look.set_shader_parameter("reach", 0.0)
	material_override = _look


# A ribbon along the arch whose face is turned to the camera.
static func _arched(from: Vector3, to: Vector3, camera: Vector3) -> ArrayMesh:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var leap := from.distance_to(to) * ARCH
	for i in PIECES + 1:
		var share := i / float(PIECES)
		var at := from.lerp(to, share) + Vector3.UP * (HEIGHT + leap * 4.0 * share * (1.0 - share))
		var way := to - from + Vector3.UP * leap * 4.0 * (1.0 - 2.0 * share)
		var across := way.cross(camera - at).normalized() * WIDTH / 2
		for edge: float in [0.0, 1.0]:
			strip.set_uv(Vector2(share, edge))
			strip.add_vertex(at + across * (edge * 2.0 - 1.0))
	return strip.commit()


func _ready() -> void:
	_run("reach", 0.0, 1.0, SHOOT_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func fade() -> void:
	_run("seen", 1.0, 0.0, FADE_TIME).tween_callback(queue_free)


func _run(parameter: String, from: float, to: float, time: float) -> Tween:
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: _look.set_shader_parameter(parameter, v), from, to, time)
	return tween
