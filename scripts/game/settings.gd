class_name Settings
extends RefCounted
## What the player set in the menu. It is kept between games.

const FILE := "user://settings.cfg"
const SECTION := "settings"

## 0 silent, 1 full.
static var sound := 0.8
static var music := 0.6
## Compared with the normal mouse speed.
static var mouse := 1.0
static var fullscreen := true
## T, N, M, L and K do their work.
static var test_keys := false
## Which of data/graphics/: 0 low, 1 medium, 2 high, 3 ultra.
static var graphics := 2
## Short notes the first time something new appears.
static var hints := true


static func _static_init() -> void:
	var file := ConfigFile.new()
	if file.load(FILE) != OK:
		return
	sound = file.get_value(SECTION, "sound", sound)
	music = file.get_value(SECTION, "music", music)
	mouse = file.get_value(SECTION, "mouse", mouse)
	fullscreen = file.get_value(SECTION, "fullscreen", fullscreen)
	test_keys = file.get_value(SECTION, "test_keys", test_keys)
	graphics = file.get_value(SECTION, "graphics", graphics)
	hints = file.get_value(SECTION, "hints", hints)


static func keep() -> void:
	var file := ConfigFile.new()
	file.set_value(SECTION, "sound", sound)
	file.set_value(SECTION, "music", music)
	file.set_value(SECTION, "mouse", mouse)
	file.set_value(SECTION, "fullscreen", fullscreen)
	file.set_value(SECTION, "test_keys", test_keys)
	file.set_value(SECTION, "graphics", graphics)
	file.set_value(SECTION, "hints", hints)
	file.save(FILE)
	apply()


static func apply() -> void:
	_set_volume(&"Sound", sound)
	_set_volume(&"Music", music)
	Graphics.apply()
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if is_full != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


static func _set_volume(bus: StringName, share: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_linear(index, share)
		AudioServer.set_bus_mute(index, share <= 0.0)
