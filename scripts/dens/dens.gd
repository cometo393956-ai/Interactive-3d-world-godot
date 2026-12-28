class_name Dens
extends Node3D
## All caves and the villa's rooms: their mouths on the land, going in and
## out, and what was taken or beaten there.

signal entered(den: Den)
signal left
## A boss down there has seen Alex.
signal boss_woke(boss: DenMonster)
signal said(text: String)
signal page_found(number: int)
signal portal_broken

# High above the land, where nothing else is.
const PLACE := Vector3(0.0, 400.0, 0.0)
const FAR_OUTSIDE := 600.0
const FAR_INSIDE := 120.0
const SAFE_DEPTH := 12.0

@export var config: DensConfig
@export var clock: GameClock
@export var player: Player
@export var ground: TestGround
@export var villa: Villa
@export var exam: Exam
@export var day_night: DayNight
@export var pack: VillaMonsters

## The place he is in now, or null.
var den: Den

# What was done, and on which day.
var _done: Dictionary[String, int] = {}
var _pages: Array[int] = []
var _is_moving := false
var _back := Vector3.ZERO
var _back_yaw := 0.0
var _shade: ColorRect

@onready var _camera: Camera3D = player.get_node("CameraRig/Camera")


func _ready() -> void:
	add_to_group(Progress.SAVED)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_shade = ColorRect.new()
	_shade.color = Color(0, 0, 0, 0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_shade)
	for place in config.places:
		_open_mouth(place)


func _physics_process(_delta: float) -> void:
	# Whoever slips through the rock is put back at the start.
	if den != null and not _is_moving and player.global_position.y < PLACE.y - SAFE_DEPTH:
		_stand(den.to_global(den.start.origin))


## Alex is under the ground or in the villa's rooms.
func is_inside() -> bool:
	return den != null


func enter(place: DenConfig) -> void:
	if den != null or _is_moving or player.is_dead():
		return
	await _darken()
	if player.is_dead():
		_brighten()
		return
	_back = player.global_position
	_back_yaw = player.view_yaw()
	den = VillaHall.new() if not place.plan.is_empty() else Cave.new()
	den.config = place
	den.player = player
	den.exam = exam
	den.keeper = self
	den.position = PLACE
	add_child(den)
	den.build()
	den.way_out.used.connect(leave)
	den.guard_woke.connect(func(guard: DenMonster) -> void:
		if guard.config.is_boss:
			boss_woke.emit(guard))
	day_night.indoors = place
	_camera.far = FAR_INSIDE
	_stand(den.to_global(den.start.origin))
	_look(den.start.basis.get_euler().y)
	entered.emit(den)
	_brighten()


func leave() -> void:
	if den == null or _is_moving:
		return
	await _darken()
	den.queue_free()
	den = null
	day_night.indoors = null
	_camera.far = FAR_OUTSIDE
	if not player.is_dead():
		_stand(_back)
		_look(_back_yaw + PI)
	left.emit()
	_brighten()


## Remembers that this was done today.
func note(key: String) -> void:
	_done[key] = clock.day


func is_noted(key: String) -> bool:
	return _done.has(key)


## Guards come back each morning, a boss never does.
func is_beaten(key: String, for_good: bool) -> bool:
	return _done.has(key) and (for_good or _done[key] == clock.day)


func is_mined(key: String) -> bool:
	return _done.has(key) and clock.day - _done[key] < config.gem_days


func tell(text: String) -> void:
	said.emit(text)


## Monsters hit harder on later days.
func strength() -> float:
	return pack.config.strength_on(clock.day)


func has_page(number: int) -> bool:
	return number in _pages


func pages() -> Array[int]:
	return _pages


func take_page(number: int) -> void:
	if not has_page(number):
		_pages.append(number)
		_pages.sort()
		page_found.emit(number)


## The portal was broken since the morning, so fewer attack tonight.
func is_portal_broken() -> bool:
	return is_beaten("portal", false)


func break_portal() -> void:
	note("portal")
	portal_broken.emit()


func save_key() -> String:
	return "dens"


func to_save() -> Dictionary:
	return {"done": _done.duplicate(), "pages": _pages.duplicate()}


func from_save(data: Dictionary) -> void:
	_done.clear()
	for key: String in data.done:
		_done[key] = int(data.done[key])
	_pages.clear()
	for number: float in data.pages:
		_pages.append(int(number))


func _open_mouth(place: DenConfig) -> void:
	var door := Interactable.new()
	door.radius = 3.0
	door.prompt = place.entry_text
	door.used.connect(enter.bind(place))
	if not place.plan.is_empty():
		villa.add_child(door)
		door.position = Vector3(place.mouth.x, 0.6, place.mouth.y)
		return
	var mouth: Node3D = config.mouth_scene.instantiate()
	mouth.position = Vector3(place.mouth.x, ground.height_at(place.mouth.x, place.mouth.y), place.mouth.y)
	mouth.rotation.y = deg_to_rad(place.mouth_turn)
	add_child(mouth)
	mouth.add_child(door)
	door.position = Vector3(0, 0, 0.8)


func _stand(at: Vector3) -> void:
	player.global_position = at
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()


func _look(yaw: float) -> void:
	player.look_along(yaw)


func _darken() -> void:
	_is_moving = true
	player.set_physics_process(false)
	var fade := create_tween()
	fade.tween_property(_shade, "color:a", 1.0, config.fade_time)
	await fade.finished


func _brighten() -> void:
	player.set_physics_process(true)
	_is_moving = false
	var fade := create_tween()
	fade.tween_interval(0.1)
	fade.tween_property(_shade, "color:a", 0.0, config.fade_time * 1.5)
