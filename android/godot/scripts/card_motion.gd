class_name CardMotion
## The movement a player gave a card's artwork (motion_editor.gd), kept in user://card-motion on this device only: a file
## for each card with {lines, strength, size, movement}, as motion_maker.gd reads and makes them.

const FOLDER := "user://card-motion"
const KIND := ".motion"
const STRENGTHS := {"GENTLE": 0.55, "NORMAL": 1.0, "STRONG": 1.6}
const FIRST_STRENGTH := "NORMAL"
const MOST_GLOWS := 8 # as many as finish.gdshaderinc has room for
const GLOW_SIZE := 0.045

static var _motions := {}


static func read() -> void:
	_motions = {}
	for file in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		if not file.ends_with(KIND):
			continue
		var motion: Variant = FileAccess.open(FOLDER.path_join(file), FileAccess.READ).get_var()
		if motion is Dictionary and motion.has("movement"):
			_motions[file.to_int()] = motion


static func has(code: int) -> bool:
	return _motions.has(code)


static func of(code: int) -> Dictionary:
	return _motions.get(code, {})


## Writes a new file first: a phone that stops in the middle must not lose the old one.
static func keep(code: int, motion: Dictionary) -> void:
	_motions[code] = motion
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var path := _path(code)
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if not file or not file.store_var(_plain(motion)):
		push_error("The movement of card %d could not be saved." % code)
		return
	file.close()
	DirAccess.rename_absolute(path + ".new", path)


static func forget(code: int) -> void:
	if _motions.erase(code):
		DirAccess.remove_absolute(_path(code))


static func _path(code: int) -> String:
	return FOLDER.path_join("%d%s" % [code, KIND])


static func _plain(motion: Dictionary) -> Dictionary:
	var plain := motion.duplicate()
	plain.erase("picture")
	return plain


## Where the whole picture that the lines were drawn on would lie on the card, as shares of the card.
static func window(code: int, size: Vector2) -> Rect2:
	var own := CardPictures.of(code)
	if not own:
		return Finish.CUT_WINDOW
	var shown := CardPictures.window(own)
	var part := CardPictures.part(own, size, shown.size * Vector2(Places.CARD.x, Places.CARD.y))
	return Rect2(shown.position - part.position / part.size * shown.size, size / part.size * shown.size)


## Tells a card's shader (finish.gdshaderinc) its movement, or that it has none.
static func dress(look: ShaderMaterial, code: int, motion := of(code)) -> void:
	look.set_shader_parameter("swung", not motion.is_empty())
	if not motion:
		return
	if not motion.has("picture"):
		motion.picture = MotionMaker.picture(motion.movement)
	var place := window(code, motion.size)
	look.set_shader_parameter("swing", motion.picture)
	look.set_shader_parameter("swing_window", Vector4(place.position.x, place.position.y, place.size.x, place.size.y))
	look.set_shader_parameter("swing_strength", STRENGTHS[motion.strength])
	var glows := PackedVector2Array()
	for line: Dictionary in motion.lines:
		if line.kind == MotionMaker.GLOW and glows.size() < MOST_GLOWS:
			glows.append(line.points[0])
	look.set_shader_parameter("glow_count", glows.size())
	glows.resize(MOST_GLOWS)
	look.set_shader_parameter("glows", glows)
	look.set_shader_parameter("glow_size", GLOW_SIZE * motion.size / maxf(motion.size.x, motion.size.y))
