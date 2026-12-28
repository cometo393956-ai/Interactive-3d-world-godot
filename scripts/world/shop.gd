class_name Shop
extends Node3D
## Elira's little shop near the house. She serves by day; at dusk the
## shutter comes down and she goes home by a way of her own.

const SHUT_TIME := 1.2
# How much of the shutter is still seen when it is rolled up.
const ROLLED_UP := 0.06
const TURN_SPEED := 3.0
const LOOK_RANGE := 9.0
const TALK_TIME := 4.0

@export var clock: GameClock
@export var player: Player
@export var screen: ShopScreen
@export var ground: TestGround

var is_open := true

var _talk_left := 0.0

@onready var _elira: Actor = $Elira
@onready var _shutter: Node3D = $Shutter
@onready var _counter: Interactable = $Counter


func _ready() -> void:
	position.y = ground.height_at(position.x, position.z)
	_model_shutter()
	clock.phase_changed.connect(func(_phase: GameClock.Phase) -> void: _update(true))
	_counter.used.connect(_serve)
	screen.bought.connect(func(_title: String) -> void: _talk_left = TALK_TIME)
	_update(false)
	# The saved time of day arrives a moment later.
	_update.call_deferred(false)


func _process(delta: float) -> void:
	if not is_open:
		return
	_talk_left -= delta
	var way := player.global_position - _elira.global_position
	var is_close := Vector2(way.x, way.z).length() < LOOK_RANGE
	var wanted := &"Talk" if _talk_left > 0.0 and is_close else &"Idle"
	if _elira.clip != wanted:
		_elira.play(wanted)
	var goal := atan2(way.x, way.z) if is_close else global_rotation.y
	_elira.global_rotation.y = rotate_toward(_elira.global_rotation.y, goal, TURN_SPEED * delta)


func _serve() -> void:
	if is_open:
		_talk_left = TALK_TIME
		screen.open()


## The shutter is part of the model, but moves by itself.
func _model_shutter() -> void:
	var planks: Node3D = $Model.find_child("shutter")
	planks.reparent(_shutter, false)
	planks.position.y = -_shutter.position.y


func _update(slowly: bool) -> void:
	is_open = clock.phase == GameClock.Phase.DAY
	_counter.is_usable = is_open
	_counter.prompt = "Shop with Elira" if is_open else "Elira's shop is closed. She opens at 06:00"
	_elira.visible = is_open
	$Shutter/ShutterBody/Shape.set_deferred("disabled", is_open)
	var length := ROLLED_UP if is_open else 1.0
	if slowly:
		create_tween().tween_property(_shutter, "scale:y", length, SHUT_TIME)
	else:
		_shutter.scale.y = length
