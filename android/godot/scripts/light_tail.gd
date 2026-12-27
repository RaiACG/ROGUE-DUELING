class_name LightTail
extends MeshInstance3D
## The ribbon of light behind something that flies: it follows the way the thing really took, broad and bright at its head,
## and thins out to nothing.

const SHADER := preload("res://shaders/light_tail.gdshader")
## How long a place it passed stays alight, in seconds.
const LIFE := 0.3
## A shorter step than this adds no new place: the ribbon would fold onto itself.
const STEP := 0.04

var _leader: Node3D
var _width: float
var _shining: float # the seconds for which it still follows its leader
var _places: Array[Vector3] = [] # the newest first
var _ages: Array[float] = []
var _ribbon := ImmediateMesh.new()


func _init(leader: Node3D, width: float, color: Color, time: float) -> void:
	_leader = leader
	_width = width
	_shining = time
	mesh = _ribbon
	# It is drawn where it was flown, whatever holds it.
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var look := ShaderMaterial.new()
	look.shader = SHADER
	look.set_shader_parameter("tint", color)
	material_override = look


func _process(delta: float) -> void:
	_shining -= delta
	for i in _ages.size():
		_ages[i] += delta
	while _ages and _ages.back() > LIFE:
		_ages.pop_back()
		_places.pop_back()
	if _shining > 0.0 and is_instance_valid(_leader) and _leader.is_inside_tree():
		_follow(_leader.global_position)
	elif _places.is_empty():
		queue_free()
	_draw_ribbon()


# The head always sits on the leader; a place is left behind once it is a step away.
func _follow(head: Vector3) -> void:
	if _places.size() > 1 and _places[1].distance_to(head) < STEP:
		_places[0] = head
		_ages[0] = 0.0
		return
	_places.push_front(head)
	_ages.push_front(0.0)


func _draw_ribbon() -> void:
	_ribbon.clear_surfaces()
	if _places.size() < 2:
		return
	var eye := get_viewport().get_camera_3d().global_position
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _places.size():
		var along := _places[maxi(i - 1, 0)] - _places[mini(i + 1, _places.size() - 1)]
		var side := (eye - _places[i]).cross(along).normalized() * _width / 2
		var share := _ages[i] / LIFE
		for edge: float in [0.0, 1.0]:
			_ribbon.surface_set_uv(Vector2(share, edge))
			_ribbon.surface_add_vertex(_places[i] + side * (edge * 2.0 - 1.0))
	_ribbon.surface_end()
