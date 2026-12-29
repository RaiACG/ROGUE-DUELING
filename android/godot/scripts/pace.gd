class_name Pace
extends Node
## Keeps the duel fluid. The table is drawn with fewer points than the display has and sharpened by the graphics chip
## (MetalFX); words and buttons over it stay as sharp as the display. When too many frames come late the picture gives
## up one step of LEVELS, and the step that proved fluid is kept for the next start. The setting "Picture" can hold one of
## HELD instead: it keeps all its effects and only draws fewer points, by EASE, when it falls behind.

const FILE := "user://pace.cfg"
const SECTION := "pace"
## From the finest to the lightest: share of the display's points in each direction, edge smoothing, reflections, contact
## shadows.
const LEVELS := [
	[0.77, Viewport.MSAA_4X, true, true],
	[0.67, Viewport.MSAA_2X, true, true],
	[0.67, Viewport.MSAA_2X, false, true],
	[0.59, Viewport.MSAA_2X, false, false],
	[0.5, Viewport.MSAA_DISABLED, false, false],
]
## What the setting "Picture" holds; "ultra" draws every point of the display, "max" adds what Lavish has. A
## recording showed that all points at once are too many for the phone (15 frames a second), so it leaves some to the
## sharpening.
const HELD := {
	"finest": [0.77, Viewport.MSAA_4X, true, true],
	"ultra": [1.0, Viewport.MSAA_4X, true, true],
	"max": [0.77, Viewport.MSAA_2X, true, true],
}
## The share of its points in each direction that a held picture draws, from its first step on. The last step of Max also
## goes without what Lavish adds.
const EASE := [1.0, 0.88, 0.77, 0.68]
const EASED := "eased"
const LAVISH := "max"
## On a computer, whose graphics card has more to give: "max" draws more points than the display has, which smooths every
## edge, and the others more of the display's.
const FINER := {"max": [1.25, Viewport.MSAA_4X, true, true]}
const DESKTOP_GAIN := 1.0 / 0.77
const FIRST := 1
## Frames a second: a steady 60, so that the graphics chip has time for more in each.
const FRAMES := 60
## A frame this many times too long is late; one far longer than that is a moment of loading, which no level changes.
const LATE := 1.35
const LOADING := 6.0
## When the frames of a window take this many times too long on average, it gives up two steps at once.
const FAR_BEHIND := 2.2
## So many frames are looked at together, and this share of them may be late.
const WINDOW := 60
const TOLERATED := 0.12 # a recording showed 48 frames a second staying below 0.3

## Whether a duel is on: the menus need no measuring.
var measuring := false:
	set(value):
		measuring = value
		_seen = 0
		_late = 0
		_spent = 0.0
		_apply()
var _level := FIRST
var _picture := ""
var _eased := 0
var _on_desktop := Desktop.is_on()
# Tests draw as they are told.
var _adapts := (OS.has_feature("mobile") or _on_desktop) and not Autoplay.is_on()
var _environment: Environment
var _seen := 0
var _late := 0
var _spent := 0.0


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(FILE)
	_level = clampi(file.get_value(SECTION, "level", FIRST), 0, LEVELS.size() - 1)
	_eased = clampi(file.get_value(SECTION, EASED, 0), 0, EASE.size() - 1)
	if _adapts:
		get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if _on_desktop \
				else Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	_apply()


## The arena's environment, whose effects belong to the levels.
func take(environment: Environment) -> void:
	_environment = environment
	_apply()


## Holds a picture of HELD; any other name lets the pace choose. A newly chosen one starts with all its points.
func hold(picture: String) -> void:
	if _picture and picture != _picture:
		_eased = 0
		_save()
	_picture = picture
	_apply()


func _give_up(steps: int) -> void:
	if HELD.has(_picture):
		_eased = mini(_eased + steps, EASE.size() - 1)
	else:
		_level = mini(_level + steps, LEVELS.size() - 1)
	_apply()
	_save()


func _is_lightest() -> bool:
	return _eased == EASE.size() - 1 if HELD.has(_picture) else _level == LEVELS.size() - 1


func _save() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "level", _level)
	file.set_value(SECTION, EASED, _eased)
	file.save(FILE)


func _apply() -> void:
	if not is_inside_tree():
		return
	var level: Array = HELD.get(_picture, LEVELS[_level])
	var share: float = level[0]
	if _on_desktop:
		level = FINER.get(_picture, level)
		share = maxf(minf(share * DESKTOP_GAIN, 1.0), level[0])
	if HELD.has(_picture):
		share *= EASE[_eased]
	var view := get_viewport()
	if _adapts:
		# The pictures behind the menus are as sharp as the display.
		view.scaling_3d_scale = share if measuring else 1.0
	view.msaa_3d = level[1]
	if _environment and _environment.background_mode == Environment.BG_SKY:
		_environment.ssr_enabled = level[2]
		_environment.ssao_enabled = level[3]
	if _environment:
		Lavish.apply(_picture == LAVISH and not _is_lightest(), view, _environment)


func _process(delta: float) -> void:
	if not measuring or not _adapts:
		return
	# The duel's speed setting and the pause of a hit stretch the time.
	var time := delta / Engine.time_scale * FRAMES
	if time > LOADING:
		return
	_seen += 1
	_spent += time
	if time > LATE:
		_late += 1
	if _seen < WINDOW:
		return
	if _late > WINDOW * TOLERATED and not _is_lightest():
		_give_up(2 if _spent > WINDOW * FAR_BEHIND else 1)
	_seen = 0
	_late = 0
	_spent = 0.0
