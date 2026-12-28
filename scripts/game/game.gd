class_name Game
extends RefCounted
## Carries the game from one scene to the next: which mode is played, how it
## was this morning, and what stays true for good.

enum Mode { STORY, FREE_ROAM }

const MENU := "res://scenes/menu/main_menu.tscn"
const WORLD := "res://scenes/main.tscn"
const ENDING := "res://scenes/ending/study.tscn"
const PROFILE := "profile.json"
const FILES: Dictionary[Mode, String] = {Mode.STORY: "story.json", Mode.FREE_ROAM: "free_roam.json"}

static var folder := "user://"
static var mode := Mode.STORY
## Everything as it was this morning. Empty at the start of a new game.
static var morning := {}
## False when the world was opened without the menu, as the tests do.
static var keeps_files := false
## The grade Miss Lucy is about to give.
static var result := {}
## Kept for good: exam passed, best grade, hints already shown.
static var profile := {"passed": false, "best": 0, "hints": []}


static func _static_init() -> void:
	profile.merge(_read(PROFILE), true)


## For tests: other files than the player's own.
static func use_folder(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)
	folder = path
	profile = {"passed": false, "best": 0, "hints": []}


static func forget_folder() -> void:
	if folder == "user://":
		return
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	DirAccess.remove_absolute(folder)


static func has_save(of: Mode) -> bool:
	return not _read(FILES[of]).is_empty()


static func start_new(which: Mode) -> void:
	mode = which
	keeps_files = true
	morning = {}
	if which == Mode.FREE_ROAM:
		morning = _read(FILES[Mode.FREE_ROAM])
	else:
		profile.hints = []
	_go(WORLD)


static func carry_on(which: Mode) -> void:
	mode = which
	keeps_files = true
	morning = _read(FILES[which])
	_go(WORLD)


## Back to this morning, with what he had then.
static func try_again() -> void:
	_go(WORLD)


static func to_menu() -> void:
	_go(MENU)


## Alex failed. This stays on his record, however often he tries again.
static func note_death() -> void:
	if morning.has("exam"):
		morning.exam.deaths += 1
		_keep_morning()


## Remembers how everything is now. saved: every node that has something.
static func save_morning(saved: Array[Node]) -> void:
	morning = {}
	for node in saved:
		morning[node.save_key()] = node.to_save()
	# As it will be when it comes back from the file.
	morning = JSON.parse_string(JSON.stringify(morning))
	_keep_morning()


static func restore_morning(saved: Array[Node]) -> void:
	for node in saved:
		if morning.has(node.save_key()):
			node.from_save(morning[node.save_key()])


## The exam is passed: on to Miss Lucy's study.
static func pass_exam(grade: Dictionary, saved: Array[Node]) -> void:
	result = grade
	profile.passed = true
	profile.best = maxi(int(profile.best), int(grade.total))
	keep_profile()
	if keeps_files:
		# Free Roam goes on with all he has earned.
		mode = Mode.FREE_ROAM
		save_morning(saved)
		mode = Mode.STORY
		DirAccess.remove_absolute(folder + FILES[Mode.STORY])
	_go(ENDING)


static func keep_profile() -> void:
	_write(PROFILE, profile)


static func _keep_morning() -> void:
	if keeps_files:
		_write(FILES[mode], morning)


static func _go(scene: String) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	tree.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	tree.change_scene_to_file(scene)


## Empty when there is no such file, or it is damaged.
static func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(folder + file):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + file))
	return data if data is Dictionary else {}


## The old file stays until the new one is complete.
static func _write(file: String, data: Dictionary) -> void:
	var target := folder + file
	var writer := FileAccess.open(target + ".new", FileAccess.WRITE)
	if writer == null:
		push_warning("Could not save " + target)
		return
	writer.store_string(JSON.stringify(data, "\t"))
	writer.close()
	DirAccess.rename_absolute(target + ".new", target)
