class_name AlexBody
extends Node3D
## Moves Alex's model: picks and mixes his clips from what the player does.

# Speed -> metres a full stride (two steps) covers, measured on the clips.
const STRIDES: Dictionary[float, float] = {1.15: 1.54, 2.6: 3.0, 4.0: 4.4, 7.0: 5.6}
const SNEAK_STRIDES: Dictionary[float, float] = {2.0: 1.6}
const AIM_STRIDES: Dictionary[float, float] = {2.6: 2.9, 4.0: 4.3}
# Speeds at which these clips play unmixed. Their runners take longer steps
# than Alex, so he never quite gets there.
const WALK := 1.15
const RUN := 5.5
const SPRINT := 8.5
const FULL_STRAFE := 5.5
# The idle clips take this long.
const IDLE_TIME := 2.5
const MIX_SPEED := 10.0
const RAISE_SPEED := 18.0
# Steps and bumps take him off the ground for less than this.
const AIR_DELAY := 0.1
const CLIMB_SPEED := 7.0
const MAX_PITCH := deg_to_rad(60.0)

## Climbing and sitting in a tree.
@export var tree_clips: AnimationLibrary

var _tree: AnimationTree
var _in_tree := 0.0
var _sits := 0.0
var _speed := 0.0
var _strafe := Vector2.ZERO
var _crouch := 0.0
var _armed := 0.0
var _air := 0.0
var _air_time := 0.0
var _player: Player


func setup(player: Player) -> void:
	_player = player
	_build()
	_player.gun.fired.connect(func(_end: Vector3, _normal: Vector3, _hit: bool) -> void: _play(&"Shoot"))
	_player.gun.reload_started.connect(func() -> void: _play(&"Reload"))
	_player.was_hit.connect(func(_hit: Hit) -> void: _play(&"Hurt"))
	_player.died.connect(func() -> void: _tree.set("parameters/Life/transition_request", "dead"))


func _process(delta: float) -> void:
	if _player.is_dead():
		return
	var local := (get_parent() as Node3D).global_basis.inverse() * _player.velocity
	var flat := Vector2(local.x, local.z)
	var mix := 1.0 - exp(-MIX_SPEED * delta)
	_speed = lerpf(_speed, flat.length(), mix)
	_strafe = _strafe.lerp(flat, mix)
	_air_time = 0.0 if _player.is_on_floor() else _air_time + delta
	_crouch = lerpf(_crouch, 1.0 if _player.is_crouching else 0.0, mix)
	_air = lerpf(_air, 1.0 if _air_time > AIR_DELAY else 0.0, mix)
	var is_armed := _player.is_aiming or _player.is_hip_firing
	_armed = lerpf(_armed, 1.0 if is_armed else 0.0, 1.0 - exp(-RAISE_SPEED * delta))

	var climber := _player.climber
	_in_tree = lerpf(_in_tree, 1.0 if climber.tree != null else 0.0, 1.0 - exp(-CLIMB_SPEED * delta))
	_sits = lerpf(_sits, 1.0 if climber.is_on_branch() else 0.0, 1.0 - exp(-CLIMB_SPEED * delta))
	_tree.set("parameters/InTree/blend_amount", _in_tree)
	_tree.set("parameters/TreePose/blend_amount", _sits)
	_tree.set("parameters/Move/blend_position", _speed)
	_tree.set("parameters/MovePace/scale", ClipTree.pace(_speed, STRIDES, IDLE_TIME))
	_tree.set("parameters/Sneak/blend_position", _speed)
	_tree.set("parameters/SneakPace/scale", ClipTree.pace(_speed, SNEAK_STRIDES, IDLE_TIME))
	_tree.set("parameters/Strafe/blend_position", (_strafe / FULL_STRAFE).limit_length(1.0))
	_tree.set("parameters/StrafePace/scale", ClipTree.pace(_speed, AIM_STRIDES, IDLE_TIME))
	_tree.set("parameters/Stance/blend_amount", _armed)
	_tree.set("parameters/Crouch/blend_amount", _crouch)
	_tree.set("parameters/Air/blend_amount", _air)
	_tree.set("parameters/Raise/blend_amount", _armed)
	_tree.set("parameters/Pitch/blend_position", clampf(_player.view_pitch() / MAX_PITCH, -1.0, 1.0))


func _build() -> void:
	var skeleton: Skeleton3D = find_child("Skeleton3D")
	var clips := ClipTree.new(find_child("AnimationPlayer"), skeleton)
	clips.add(&"Move", clips.strides({0.0: &"Idle", WALK: &"Walk", RUN: &"Run", SPRINT: &"Sprint"}))
	clips.add(&"MovePace", AnimationNodeTimeScale.new(), [&"Move"])
	clips.add(&"Strafe", clips.strides_around(&"AimIdle", &"AimForward", &"AimBack", &"AimLeft", &"AimRight"))
	clips.add(&"StrafePace", AnimationNodeTimeScale.new(), [&"Strafe"])
	clips.add(&"Stance", AnimationNodeBlend2.new(), [&"MovePace", &"StrafePace"])
	clips.add(&"Sneak", clips.strides({0.0: &"CrouchIdle", 1.2: &"CrouchWalk"}))
	clips.add(&"SneakPace", AnimationNodeTimeScale.new(), [&"Sneak"])
	clips.add(&"Crouch", AnimationNodeBlend2.new(), [&"Stance", &"SneakPace"])
	clips.add(&"AirClip", clips.clip(&"Air"))
	clips.add(&"Air", AnimationNodeBlend2.new(), [&"Crouch", &"AirClip"])

	(find_child("AnimationPlayer") as AnimationPlayer).add_animation_library(&"tree", tree_clips)
	clips.add(&"ClimbClip", clips.clip(&"tree/Climb"))
	clips.add(&"SitClip", clips.clip(&"tree/Sit"))
	clips.add(&"TreePose", AnimationNodeBlend2.new(), [&"ClimbClip", &"SitClip"])
	clips.add(&"InTree", AnimationNodeBlend2.new(), [&"Air", &"TreePose"])

	# From the chest up he points the rifle where the player looks.
	var pitch := AnimationNodeBlendSpace1D.new()
	pitch.add_blend_point(clips.clip(&"AimDown"), -1.0, -1, &"down")
	pitch.add_blend_point(clips.clip(&"Aim"), 0.0, -1, &"level")
	pitch.add_blend_point(clips.clip(&"AimUp"), 1.0, -1, &"up")
	clips.add(&"Pitch", pitch)
	var raised := AnimationNodeBlend2.new()
	clips.only_from(raised, &"spine_02")
	clips.add(&"Raise", raised, [&"InTree", &"Pitch"])
	clips.only_from(clips.add_shot(&"Reload", &"Reload", &"Raise", false, 0.12, 0.2), &"spine_02")
	clips.add_shot(&"Shoot", &"ShootAdd", &"Reload", true, 0.0, 0.05)
	clips.add_shot(&"Hurt", &"HitAdd", &"Shoot", true)

	var life := AnimationNodeTransition.new()
	life.add_input("alive")
	life.add_input("dead")
	life.xfade_time = 0.15
	clips.add(&"DeathClip", clips.clip(&"Death"))
	clips.add(&"Life", life, [&"Hurt", &"DeathClip"])
	_tree = clips.start(&"Life")
	_tree.set("parameters/Life/transition_request", "alive")


func _play(shot: StringName) -> void:
	_tree.set("parameters/%s/request" % shot, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)

