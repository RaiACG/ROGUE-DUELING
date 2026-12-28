class_name MotionMaker
## Turns the lines a player drew along a picture (motion_editor.gd) into its movement, and finds such lines by itself.
##
## A line {kind, points} runs from where a part is attached to its tip, in shares of the picture. SWAY: the part swings
## like a chain, its tip farthest and last. HOLD: nothing moves there. GLOW: a single point that shines.
## The movement is one small picture: at each place the way of the swing at its middle (red, green) and a quarter of a
## swing later (blue, alpha), again in shares of the picture. finish.gdshaderinc plays it.

const SWAY := "sway"
const HOLD := "hold"
const GLOW := "glow"
## The movement's places in each direction.
const GRID := 80
const JOINTS := 4
## How far the joints of a line turn at the least and the most, from its root to its tip, in radians.
const TURNS := Vector2(0.03, 0.13)
const LAG := 0.55 # between two joints, in radians of the swing
const LINE_LAG := 1.9 # between two lines
## How far beside a line its part reaches, as a share of the line's length, and its limits as shares of the picture.
const REACH := 0.3
const REACHES := Vector2(0.03, 0.13)
const HOLD_REACH := 0.075
## Where a part's pull ends, as a multiple of its reach.
const FAR := 2.2
const PULL_BYTES := 8 # of one place

## How the automatic lines are found: on a small picture of the outline.
const LOOK := 72
const SEEN := 0.5
const TIP_ROOM := 5 # a tip is the farthest place this far around
const TIPS := 8
## A part begins this far down from its tip, and only what is this far from the body's middle is one, as shares of the
## farthest tip's distance.
const PART_SHARE := 0.45
const LEAST_FAR := 0.4
const FEET := 0.86 # what is lower in the figure stands on the ground
const SMOOTHING := 6 # times
const STEPS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1),
]


## The movement of `lines` on a picture of the shape `size`, as half floats for picture().
static func movement(lines: Array, size: Vector2) -> PackedByteArray:
	var shape := size / maxf(size.x, size.y)
	var ways := PackedColorArray()
	var weights := PackedFloat32Array()
	ways.resize(GRID * GRID)
	ways.fill(Color(0, 0, 0, 0))
	weights.resize(GRID * GRID)
	var number := 0
	for line: Dictionary in lines:
		if line.kind == SWAY:
			_add_chain(chain(line.points, shape), shape, number * LINE_LAG, ways, weights)
			number += 1
	for i in ways.size():
		ways[i] /= maxf(weights[i], 1.0)
	for line: Dictionary in lines:
		if line.kind == HOLD:
			_hold(line.points, shape, ways)
	var bytes := PackedByteArray()
	bytes.resize(GRID * GRID * PULL_BYTES)
	for i in ways.size():
		var way := ways[i]
		bytes.encode_half(i * PULL_BYTES, way.r / shape.x)
		bytes.encode_half(i * PULL_BYTES + 2, way.g / shape.y)
		bytes.encode_half(i * PULL_BYTES + 4, way.b / shape.x)
		bytes.encode_half(i * PULL_BYTES + 6, way.a / shape.y)
	return bytes


static func picture(bytes: PackedByteArray) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(GRID, GRID, false, Image.FORMAT_RGBAH, bytes))


## The joints and the tip of a line, evenly spaced along it, in a room where both directions measure the same.
static func chain(points: Array, shape: Vector2) -> PackedVector2Array:
	var curve := Curve2D.new()
	for point: Vector2 in points:
		curve.add_point(point * shape)
	var joints := PackedVector2Array()
	for i in JOINTS + 1:
		joints.append(curve.sample_baked(curve.get_baked_length() * i / JOINTS))
	return joints


static func _length(joints: PackedVector2Array) -> float:
	var length := 0.0
	for i in JOINTS:
		length += joints[i].distance_to(joints[i + 1])
	return length


# Adds one part's swing to all places near it.
static func _add_chain(
	joints: PackedVector2Array, shape: Vector2, late: float, ways: PackedColorArray, weights: PackedFloat32Array
) -> void:
	var reach := clampf(_length(joints) * REACH, REACHES.x, REACHES.y)
	# What each piece of the chain does: every joint before it turns it by a little.
	var waves := PackedVector2Array()
	for i in JOINTS:
		waves.append(Vector2.from_angle(late + LAG * i) * lerpf(TURNS.x, TURNS.y, float(i) / (JOINTS - 1)))
	_each_near(joints, reach * FAR, shape, func(index: int, place: Vector2) -> void:
		var nearest := _nearest(joints, place)
		var pull := exp(-pow(nearest.x / reach, 2.0))
		var way := Color(0, 0, 0, 0)
		for i in int(nearest.y) + 1:
			var side := (place - joints[i]).orthogonal() * pull
			way += Color(side.x * waves[i].x, side.y * waves[i].x, side.x * waves[i].y, side.y * waves[i].y)
		ways[index] += way
		weights[index] += pull)


static func _hold(points: Array, shape: Vector2, ways: PackedColorArray) -> void:
	var joints := chain(points, shape) if points.size() > 1 else PackedVector2Array([points[0] * shape, points[0] * shape])
	_each_near(joints, HOLD_REACH * FAR, shape, func(index: int, place: Vector2) -> void:
		ways[index] *= smoothstep(HOLD_REACH * 0.5, HOLD_REACH * FAR, _nearest(joints, place).x))


# Calls `change` with the number and the place of every place of the movement around a line.
static func _each_near(joints: PackedVector2Array, reach: float, shape: Vector2, change: Callable) -> void:
	var room := Rect2(joints[0], Vector2.ZERO)
	for joint in joints:
		room = room.expand(joint)
	room = room.grow(reach)
	var first := Vector2i((room.position / shape * GRID).floor()).clampi(0, GRID - 1)
	var last := Vector2i((room.end / shape * GRID).ceil()).clampi(0, GRID - 1)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			change.call(y * GRID + x, (Vector2(x, y) + Vector2(0.5, 0.5)) / GRID * shape)


# How far a place is from a line, and the number of the piece it is nearest to.
static func _nearest(joints: PackedVector2Array, place: Vector2) -> Vector2:
	var best := Vector2(INF, 0)
	for i in joints.size() - 1:
		var away := place.distance_to(Geometry2D.get_closest_point_to_segment(place, joints[i], joints[i + 1]))
		if away < best.x:
			best = Vector2(away, i)
	return best


## Lines for everything that reaches out from the middle of a figure: hair, wings, cloth, arms, weapons. `outline` is
## light where the figure is.
static func guess(outline: Image) -> Array:
	var small := outline.duplicate() as Image
	if small.is_compressed():
		small.decompress()
	small.resize(LOOK, LOOK, Image.INTERPOLATE_BILINEAR)
	var seen := {}
	for y in LOOK:
		for x in LOOK:
			var color := small.get_pixel(x, y)
			if (color.a if outline.detect_alpha() else color.r) > SEEN:
				seen[Vector2i(x, y)] = true
	if not seen:
		return []
	var ways := _ways_from(_middle(seen), seen)
	var lines := []
	for tip in _tips(ways):
		var points := []
		var place := tip
		var farthest: float = ways[tip].far
		while ways[place].far > farthest * (1.0 - PART_SHARE):
			points.push_front((Vector2(place) + Vector2(0.5, 0.5)) / LOOK)
			place = ways[place].from
		lines.append({"kind": SWAY, "points": thinned(_smoothed(points))})
	return lines


# Its ends stay where they are.
static func _smoothed(points: Array) -> Array:
	for time in SMOOTHING:
		for i in range(1, points.size() - 1):
			points[i] = (points[i - 1] + points[i] * 2.0 + points[i + 1]) / 4.0
	return points


## A line with few points, its first and last among them.
static func thinned(points: Array) -> Array:
	var kept := []
	for i in JOINTS + 1:
		var point: Vector2 = points[roundi(i * (points.size() - 1.0) / JOINTS)]
		if not kept or kept[-1] != point:
			kept.append(point)
	return kept


# The place of a figure that is deepest inside it.
static func _middle(seen: Dictionary) -> Vector2i:
	var left := seen.duplicate()
	var middle: Vector2i = seen.keys()[0]
	while left:
		var rim := left.keys().filter(func(place: Vector2i) -> bool:
			return STEPS.any(func(step: Vector2i) -> bool: return not left.has(place + step)))
		middle = rim[rim.size() / 2]
		for place: Vector2i in rim:
			left.erase(place)
	return middle


# How far every place of a figure is from its middle without leaving it, and through which neighbour one gets there.
static func _ways_from(middle: Vector2i, seen: Dictionary) -> Dictionary:
	var ways := {middle: {"far": 0.0, "from": middle}}
	var next: Array[Vector2i] = [middle]
	while next:
		var place: Vector2i = next.pop_front()
		for step in STEPS:
			var there := place + step
			var far: float = ways[place].far + step.length()
			if seen.has(there) and (not ways.has(there) or far < ways[there].far - 0.01):
				ways[there] = {"far": far, "from": place}
				next.append(there)
	return ways


# The places farthest out, each a part's tip. What stands on the ground is none.
static func _tips(ways: Dictionary) -> Array[Vector2i]:
	var places := ways.keys()
	places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return ways[a].far > ways[b].far)
	var tops := places.map(func(place: Vector2i) -> int: return place.y)
	var ground := lerpf(tops.min(), tops.max(), FEET)
	var tips: Array[Vector2i] = []
	for place: Vector2i in places:
		if ways[place].far < ways[places[0]].far * LEAST_FAR or tips.size() == TIPS:
			break
		if place.y < ground and _is_tip(place, ways):
			tips.append(place)
	return tips


static func _is_tip(place: Vector2i, ways: Dictionary) -> bool:
	for y in range(-TIP_ROOM, TIP_ROOM + 1):
		for x in range(-TIP_ROOM, TIP_ROOM + 1):
			var there: Dictionary = ways.get(place + Vector2i(x, y), {})
			if there and there.far > ways[place].far:
				return false
	return true
