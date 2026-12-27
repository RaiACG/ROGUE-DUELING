class_name LevelStars
extends Control
## The level of a summoned ace: its stars light up one after the other. An Xyz Monster's rank has dark stars.

const STEP := 0.045
const POP := 0.16
const GAP := 0.22 # between two stars, by a star's size

var _count := 0
var _star := 0.0
var _badge := Badges.LEVEL
var _time := 0.0


func _init(count: int, star: float, rank: bool) -> void:
	_count = count
	_star = star
	_badge = Badges.RANK if rank else Badges.LEVEL
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(star * (count + GAP * (count - 1)), star)


## Lights the stars up after `delay`.
func play(delay: float) -> void:
	var length := STEP * _count + POP
	create_tween().tween_method(_set_time, 0.0, length, length).set_delay(delay)


func _set_time(time: float) -> void:
	_time = time
	queue_redraw()


func _draw() -> void:
	for i in _count:
		var share := clampf((_time - i * STEP) / POP, 0.0, 1.0)
		if share <= 0.0:
			continue
		var at := Vector2(_star * (0.5 + i * (1.0 + GAP)), _star / 2)
		# Each flares up white and settles.
		var fresh := 1.0 - share
		var half := _star / 2 * (1.0 + fresh * 0.9)
		var place := Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2)
		draw_texture_rect_region(Badges.PICTURE, place, Badges.region(_badge), Color(1, 1, 1, share))
		draw_circle(at, half * Badges.ROUND, Color(1, 1, 1, fresh * share), true, -1.0, true)
