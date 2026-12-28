class_name SnowSteps
extends Node3D
## Watches Alex's feet: each step in the snow leaves a print, throws up
## snow and makes a sound. So does landing from a jump.

signal stepped(running: bool)
signal landed(strength: float)

const WORLD_MASK := 1
const FEET: Array[String] = ["ball_l", "ball_r"]
# A foot this high over the ground has been lifted; this low, it is down.
const LIFTED := 0.09
const DOWN := 0.055
# A quick step may come and go between two frames: then the lowest point seen
# counts, if it was at least this low.
const LOW := 0.16
const RAY_ABOVE := 0.6
const RAY_BELOW := 0.5
# From the ball of the foot back to the middle of the sole.
const SOLE_BACK := 0.07
# An ordinary jump lands at about this speed.
const JUMP_SPEED := 6.6
const MAX_LANDING := 2.0
# Feet that touch down with the landing are part of it.
const LANDING_TIME := 0.2

@export var config: SnowStepConfig

var _is_lifted: Array[bool] = [false, false]
var _last_height: Array[float] = [0.0, 0.0]
var _fall_speed := 0.0
var _quiet := 0.0

@onready var _player: Player = owner
@onready var _visual: Node3D = _player.get_node("Visual")
@onready var _skeleton: Skeleton3D = _visual.find_child("Skeleton3D")
@onready var _prints: Footprints = $Footprints
@onready var _spray: SnowSpray = $Spray
@onready var _step_sound: AudioStreamPlayer = $StepSound
@onready var _land_sound: AudioStreamPlayer = $LandSound


func _ready() -> void:
	_prints.setup(config.max_prints, config.print_life)
	_land_sound.volume_db = config.land_volume_db


func _physics_process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if _player.climber.tree != null:
		_fall_speed = 0.0
		_is_lifted.fill(true)
		return
	if not _player.is_on_floor():
		_fall_speed = maxf(-_player.velocity.y, 0.0)
		_is_lifted.fill(true)
		return
	if _fall_speed > config.land_speed:
		_land(_fall_speed)
	_fall_speed = 0.0
	if _player.is_dead():
		return
	for i in FEET.size():
		var foot := _foot(i)
		var height := (foot - _player.global_position).dot(_player.get_floor_normal())
		# The feet only move on drawn frames, so between those it is neither.
		var moved := height - _last_height[i]
		var was_low := _last_height[i] < LOW
		_last_height[i] = height
		if _is_lifted[i] and (height < DOWN or (was_low and moved > 0.001)):
			_is_lifted[i] = false
			if _quiet <= 0.0:
				_step(i, foot)
		elif height > LOW or (height > LIFTED and moved < -0.001):
			_is_lifted[i] = true


func _step(side: int, foot: Vector3) -> void:
	var snow := _snow_under(foot)
	if snow.is_empty():
		return
	var speed := _player.get_real_velocity().length()
	var running := speed >= config.run_speed
	_print(side, snow)
	var back := -_player.velocity.limit_length(1.0)
	if running:
		_spray.kick(snow.position, back, config.run_puffs, config.run_clumps, 1.0)
		_step_sound.volume_db = config.run_volume_db
	else:
		_spray.kick(snow.position, back, config.walk_puffs, config.walk_clumps, 0.4)
		_step_sound.volume_db = config.sneak_volume_db if _player.is_crouching else config.walk_volume_db
	_step_sound.play()
	stepped.emit(running)


func _land(speed: float) -> void:
	_quiet = LANDING_TIME
	var snow := _snow_under(_player.global_position)
	if snow.is_empty():
		return
	for i in FEET.size():
		_is_lifted[i] = false
		var under_foot := _snow_under(_foot(i))
		if not under_foot.is_empty():
			_print(i, under_foot)
	var strength := minf(speed / JUMP_SPEED, MAX_LANDING)
	_spray.burst(snow.position, roundi(config.land_puffs * strength), roundi(config.land_clumps * strength), strength)
	_land_sound.play()
	landed.emit(strength)


func _print(side: int, snow: Dictionary) -> void:
	var ahead := -_visual.global_basis.z
	_prints.stamp(snow.position - ahead * SOLE_BACK, snow.normal, ahead, side == 0)


func _foot(side: int) -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(FEET[side])).origin


## Where the snow is under a point. Empty over floors, steps and rocks.
func _snow_under(point: Vector3) -> Dictionary:
	var from := Vector3(point.x, _player.global_position.y + RAY_ABOVE, point.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * (RAY_ABOVE + RAY_BELOW), WORLD_MASK)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty() or not result.collider is TestGround or not result.collider.is_snow_shape(result.shape):
		return {}
	return result
