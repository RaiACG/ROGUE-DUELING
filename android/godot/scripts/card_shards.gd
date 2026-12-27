class_name CardShards
## A card broken into solid pieces (shatter.gdshader): cracks run from where it was hit to its edges, and others around
## that place join them.

## How far the cracks around the blow are from it, by the card's height; the last lie beyond the card.
const RINGS := [0.0, 0.09, 0.2, 0.36, 0.58, 1.3]
const SPOKES := 11
const RING_JITTER := 0.14
const SPOKE_JITTER := 0.3
const BLOW := Vector2(0.04, 0.06) # where it was hit, from the card's middle, by its height
const THICK := 0.026
const SMALLEST := 0.0008 # splinters below this area are left out

static var _mesh: ArrayMesh


## Every shard has its middle in UV2 and three random numbers as its colour.
static func mesh() -> ArrayMesh:
	if not _mesh:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for piece in _pieces():
			_add_piece(tool, piece)
		_mesh = tool.commit()
	return _mesh


static func _pieces() -> Array[PackedVector2Array]:
	var corners := []
	for ring: float in RINGS:
		var circle := PackedVector2Array()
		for spoke in SPOKES:
			var turn := TAU * (spoke + randf_range(-SPOKE_JITTER, SPOKE_JITTER)) / SPOKES
			var far := ring * randf_range(1.0 - RING_JITTER, 1.0 + RING_JITTER)
			circle.append((BLOW + Vector2.from_angle(turn) * far) * Places.CARD.y)
		corners.append(circle)
	var half := Places.CARD / 2
	var card := PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	var pieces: Array[PackedVector2Array] = []
	for ring in RINGS.size() - 1:
		for spoke in SPOKES:
			var after := (spoke + 1) % SPOKES
			var cell := PackedVector2Array([corners[ring][spoke], corners[ring + 1][spoke], corners[ring + 1][after]])
			if ring:
				cell.append(corners[ring][after])
			pieces.append_array(Geometry2D.intersect_polygons(cell, card))
	return pieces


static func _add_piece(tool: SurfaceTool, piece: PackedVector2Array) -> void:
	if Geometry2D.is_polygon_clockwise(piece):
		piece.reverse()
	var triangles := Geometry2D.triangulate_polygon(piece)
	var middle := Vector2.ZERO
	for corner in piece:
		middle += corner / piece.size()
	var area := 0.0
	for i in piece.size():
		area += (piece[i] - middle).cross(piece[(i + 1) % piece.size()] - middle) / 2
	if area < SMALLEST:
		return
	tool.set_uv2(middle)
	tool.set_color(Color(randf(), randf(), randf()))
	# Seen from its front, a side's corners go clockwise.
	for way: int in [1, -1]:
		tool.set_normal(Vector3(0, 0, way))
		for i in triangles.size():
			_add_corner(tool, piece[triangles[i if way < 0 else triangles.size() - 1 - i]], way)
	for i in piece.size():
		var from := piece[i]
		var to := piece[(i + 1) % piece.size()]
		var out := (to - from).normalized().orthogonal()
		tool.set_normal(Vector3(out.x, out.y, 0))
		for corner: Array in [[from, -1], [from, 1], [to, 1], [from, -1], [to, 1], [to, -1]]:
			_add_corner(tool, corner[0], corner[1])


static func _add_corner(tool: SurfaceTool, spot: Vector2, way: int) -> void:
	tool.set_uv(spot * Vector2(1, -1) / Places.CARD + Vector2(0.5, 0.5))
	tool.add_vertex(Vector3(spot.x, spot.y, THICK / 2 * way))
