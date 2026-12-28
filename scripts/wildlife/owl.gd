class_name Owl
extends Node3D
## Miss Lucy's owl. He sits on his post by the house, brings the task of the
## day, warns Alex in the evening and is somewhere safer at night.

signal spoke(text: String)

const FLY_TIME := 3.2
const SKY := Vector3(26.0, 17.0, -20.0)
const FLAP := 11.0
const LOOK_RANGE := 14.0
const HEAD_TURN := deg_to_rad(75.0)

@export var config: OwlConfig
@export var clock: GameClock
@export var player: Player
@export var pack: VillaMonsters
@export var task: DailyTask
@export var ground: TestGround
@export var watch: NightWatch

var is_here := true

var _life := 0.0
var _is_flying := false
var _nod := 0.0
var _chatter := 0

@onready var _bird: Node3D = $Bird
@onready var _body: Node3D = $Bird/Model.find_child("Body")
@onready var _head: Node3D = $Bird/Model.find_child("Head")
@onready var _wings: Array[Node] = [$Bird/Model.find_child("WingL"), $Bird/Model.find_child("WingR")]
@onready var _folded: Node3D = $Bird/Model.find_child("Folded")
@onready var _talk: Interactable = $Talk
@onready var _post := _bird.position


func _ready() -> void:
	position.y = ground.height_at(position.x, position.z)
	_talk.used.connect(_on_talked_to)
	task.finished.connect(func(_task: TaskConfig) -> void: _say(config.done.pick_random()))
	task.missed.connect(func(_task: TaskConfig) -> void: _say(config.missed.pick_random()))
	clock.phase_changed.connect(_on_phase_changed)
	_sit()
	_begin.call_deferred()


func _process(delta: float) -> void:
	_life += delta
	_nod = move_toward(_nod, 0.0, delta)
	if _is_flying:
		var beat := sin(_life * FLAP)
		for i in 2:
			_wings[i].rotation.z = (beat * 0.75 + 0.1) * (1.0 if i == 0 else -1.0)
		return
	if not is_here:
		return
	# He breathes, looks at Alex and moves his head when he speaks.
	_body.scale = Vector3.ONE * (1.0 + 0.012 * sin(_life * 2.1))
	var way := player.global_position - _bird.global_position
	var turn := 0.35 * sin(_life * 0.37) * smoothstep(0.2, 0.9, absf(sin(_life * 0.21)))
	if Vector2(way.x, way.z).length() < LOOK_RANGE:
		turn = clampf(angle_difference(_bird.global_rotation.y, atan2(way.x, way.z)), -HEAD_TURN, HEAD_TURN)
	_head.rotation.y = lerp_angle(_head.rotation.y, turn, 1.0 - exp(-5.0 * delta))
	_head.rotation.x = 0.12 * sin(_life * 13.0) * minf(_nod, 1.0)


## What Miss Lucy wants today, and what he thinks about it.
func _greet() -> void:
	if clock.day <= config.mornings.size() and Game.mode == Game.Mode.STORY:
		_say(config.mornings[clock.day - 1])
	else:
		_say(config.chatter.pick_random())
	_say(task.task.words)


func _begin() -> void:
	if clock.is_night():
		_leave(false)
	elif task.task == null:
		task.start_day(clock.day)
		_greet_soon()
	elif clock.phase == GameClock.Phase.DAY:
		_greet_soon()


func _greet_soon() -> void:
	await get_tree().create_timer(config.speaks_after, false, true).timeout
	if is_here and not watch.is_over:
		_greet()


func _on_phase_changed(phase: GameClock.Phase) -> void:
	if watch.is_over:
		return
	match phase:
		GameClock.Phase.DAY:
			_come()
			_greet_soon()
		GameClock.Phase.EVENING:
			_warn()
		GameClock.Phase.NIGHT:
			_leave(true)


func _warn() -> void:
	if pack.is_ready:
		_say(pack.plan().warning)


func _on_talked_to() -> void:
	if clock.phase == GameClock.Phase.EVENING:
		_warn()
	elif task.is_done or _chatter % 2 == 1:
		_say(config.chatter.pick_random())
	else:
		_say(task.task.words)
	_chatter += 1


func _say(text: String) -> void:
	if text != "":
		_nod = 2.5
		spoke.emit(text)


func _sit() -> void:
	_is_flying = false
	_folded.show()
	for wing in _wings:
		wing.hide()
	_talk.prompt = "Talk to %s" % config.owl_name


func _fly(from: Vector3, to: Vector3) -> Tween:
	_is_flying = true
	_folded.hide()
	for wing in _wings:
		wing.show()
	_talk.prompt = ""
	_bird.show()
	_bird.position = from
	var way := to - from
	_bird.rotation.y = atan2(way.x, way.z)
	_bird.reset_physics_interpolation()
	var flight := create_tween()
	flight.tween_property(_bird, "position", to, FLY_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return flight


func _leave(seen: bool) -> void:
	is_here = false
	if not seen:
		_bird.hide()
		_talk.prompt = ""
		return
	_fly(_post, SKY).tween_callback(_bird.hide)


func _come() -> void:
	is_here = true
	_fly(SKY, _post).tween_callback(func() -> void:
		_bird.rotation.y = 0.0
		_sit())
