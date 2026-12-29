class_name Desktop
extends Node
## What the app needs on a computer and the phone has from iOS: a window whose contents keep their size, the rules engine
## as a program of its own, pictures and songs from the computer's own file dialog, Escape and F11.

## An answer to the screen, as the phone's native part gives it: {t: "picture", found} or {t: "music", added, failed}.
signal picked(message: Dictionary)
## Escape was pressed where no page has a way back.
signal escaped

## Tries this out in the editor's program, where the engine is started by hand (tools/godot/duel_host.mjs).
const TRY_OUT := "--desktop"
## Closes the app again a moment after its start, as its window would (tools/godot/pc/try_app.ps1).
const TRY_CLOSE := "--close"
const CLOSE_AFTER := 5.0
## The room every page is laid out in: a larger window shows the same, larger and sharper.
const ROOM := Vector2(960, 720)
## On a wider display pages and buttons stay in the middle, this many times as wide as high; pictures and the field fill it.
const WIDEST := 2.0
const FRAMES := 240 # a second, at most; the display may show fewer
## Beside the program (tools/godot/pc/pack_app.sh).
const ENGINE := "engine/node.exe"
const ENGINE_START := "web/engine.mjs"
const PICTURES := ["*.jpg,*.jpeg,*.png,*.webp,*.bmp;Pictures"]
const SONGS := ["*.mp3,*.ogg,*.wav;Songs"]
const LONGEST_SIDE := 2560.0
const QUALITY := 0.92
## The way back of a page, for Escape.
const BACK := &"back"


## Whether the app runs on a computer, for a player and not for a test at a phone's size.
static func is_on() -> bool:
	return OS.has_feature("pc") and (OS.has_feature("template") or TRY_OUT in OS.get_cmdline_user_args())


static func fit(window: Window) -> void:
	var share := Vector2(window.size) / ROOM
	var scale := minf(share.x, share.y)
	if not is_equal_approx(window.content_scale_factor, scale):
		window.content_scale_factor = scale


## The part of the display for pages and buttons.
static func room_in(view: Vector2) -> Rect2:
	var width := minf(view.x, view.y * WIDEST)
	return Rect2((view.x - width) / 2, 0, width, view.y)


func _ready() -> void:
	get_tree().auto_accept_quit = false
	if TRY_CLOSE in OS.get_cmdline_user_args():
		get_tree().create_timer(CLOSE_AFTER).timeout.connect(_close)
	if not OS.has_feature("template"):
		return
	get_window().mode = Window.MODE_MAXIMIZED
	var folder := OS.get_executable_path().get_base_dir()
	# It ends by itself when the app does.
	if OS.create_process(folder.path_join(ENGINE), [folder.path_join(ENGINE_START)]) < 0:
		push_error("The rules engine did not start.")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_close()


# Ends at once. The usual way out first finishes every picture still loading and clears the graphics card, which on some
# computers never came to an end. Nothing is lost: all that is kept is written when it changes, and downloads under
# another name until they are whole.
func _close() -> void:
	OS.kill(OS.get_process_id())
	get_tree().quit() # where the system refuses that


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.keycode == KEY_F11:
		var window := get_window()
		window.mode = Window.MODE_MAXIMIZED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.keycode == KEY_ESCAPE:
		_go_back()


func _go_back() -> void:
	var ways := get_tree().get_nodes_in_group(BACK).filter(func(way: CutButton) -> bool: return way.is_visible_in_tree())
	if ways:
		ways[-1].pressed.emit()
	else:
		escaped.emit()


## Puts a picture of the player at PickedPicture.FILE.
func pick_picture(from: String) -> void:
	if from == "clipboard":
		_keep_picture(DisplayServer.clipboard_get_image())
		return
	DisplayServer.file_dialog_show("Choose a picture", OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false,
			DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PICTURES,
			func(chosen: bool, files: PackedStringArray, _filter: int) -> void:
				if chosen:
					_keep_picture(Image.load_from_file(files[0])))


func _keep_picture(picture: Image) -> void:
	# Only the phone finds out who is in a picture.
	DirAccess.remove_absolute(PickedPicture.OUTLINE)
	var found := picture != null and not picture.is_empty()
	if found:
		var share := minf(1.0, LONGEST_SIDE / maxi(picture.get_width(), picture.get_height()))
		if share < 1.0:
			var size := Vector2i(Vector2(picture.get_size()) * share)
			picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		found = picture.save_jpg(PickedPicture.FILE, QUALITY) == OK
	picked.emit({"t": "picture", "found": found})


## Copies songs of the player into the folder of a piece of music.
func pick_songs(folder: String) -> void:
	DisplayServer.file_dialog_show("Choose songs", OS.get_system_dir(OS.SYSTEM_DIR_MUSIC), "", false,
			DisplayServer.FILE_DIALOG_MODE_OPEN_FILES, SONGS,
			func(chosen: bool, files: PackedStringArray, _filter: int) -> void:
				if not chosen:
					return
				var added := 0
				for file in files:
					if DirAccess.copy_absolute(file, folder.path_join(file.get_file())) == OK:
						added += 1
				picked.emit({"t": "music", "added": added, "failed": files.size() - added}))
