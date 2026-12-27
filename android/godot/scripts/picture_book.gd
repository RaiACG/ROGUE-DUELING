class_name PictureBook
extends Node
## The roguelike's pictures: duelists, packs and decks. They are the web client's own files, which come with the
## app outside its Godot package (tools/godot/pack_app.sh). Read on a worker thread and kept while any screen shows them.

const IN_APP := "web/assets"
## Files of the player, given with their whole path (title_pictures.gd).
const OWN := "user://"
const IN_PROJECT := "../web/public/assets"
## On a texture: the part of it that is not see-through.
const DRAWN := &"drawn"
## The pictures fetched last stay ready for the next screen.
const KEPT := 12

static var _book: PictureBook
## Pictures by name; weak, so that a picture leaves the memory once no screen shows it and newer ones were fetched.
var _known := {}
var _recent: Array[Texture2D] = []
var _tasks: Array[int] = []


func _enter_tree() -> void:
	_book = self


func _exit_tree() -> void:
	for task in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)


## Where a file lies that comes with the app outside its Godot package.
static func path_of(file: String) -> String:
	if file.begins_with(OWN):
		return file
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join(IN_PROJECT).path_join(file)
	return OS.get_executable_path().get_base_dir().path_join(IN_APP).path_join(file)


## Gives `take` the picture's texture, at once or when it is read. Nothing happens for a missing picture. `take` should be a
## method of the node that shows it (`set_texture`), not a lambda: it is then left out once the node is gone.
static func fetch(file: String, take: Callable) -> void:
	if file.is_empty():
		return
	var known: WeakRef = _book._known.get(file)
	var texture: Texture2D = known.get_ref() if known else null
	if texture:
		_book._keep(texture)
		take.call(texture)
	else:
		_book._tasks.append(WorkerThreadPool.add_task(_book._read.bind(path_of(file), file, take)))


## Reads a file of the player at once, so that fetch() has it ready as long as the texture returned is kept; null when it
## cannot be read. For the first picture of all: nothing else is on the display that could stand still meanwhile.
static func read_now(file: String) -> Texture2D:
	var image := Image.new()
	if image.load(path_of(file)) != OK:
		return null
	image.generate_mipmaps()
	var texture := ImageTexture.create_from_image(image)
	_book._known[file] = weakref(texture)
	return texture


## The part of a fetched picture that is not see-through, in its pixels.
static func drawn(texture: Texture2D) -> Rect2:
	return texture.get_meta(DRAWN, Rect2(Vector2.ZERO, texture.get_size()))


func _keep(texture: Texture2D) -> void:
	_recent.erase(texture)
	_recent.append(texture)
	if _recent.size() > KEPT:
		_recent.pop_front()


# On a worker thread.
func _read(path: String, file: String, take: Callable) -> void:
	var image := Image.new()
	if image.load(path) == OK:
		var drawn := image.get_used_rect()
		image.generate_mipmaps()
		_give.call_deferred(image, drawn, file, take)


func _give(image: Image, drawn: Rect2i, file: String, take: Callable) -> void:
	var texture := ImageTexture.create_from_image(image)
	texture.set_meta(DRAWN, Rect2(drawn))
	_known[file] = weakref(texture)
	_keep(texture)
	if take.is_valid():
		take.call(texture)
