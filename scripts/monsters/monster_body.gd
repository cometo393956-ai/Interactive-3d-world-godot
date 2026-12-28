class_name MonsterBody
extends Node3D
## How a monster looks: its model and clips, eyes that show its mood, hit
## reactions and death. The hurtboxes follow its bones.

const FLASH_TIME := 0.14
const FLASH_ALPHA := 0.55
const IDLE_TIME := 1.4
const MIX_SPEED := 8.0
# Length of the attack clips. Their blow lands after 0.5 s.
const SWING_LENGTH := 1.2
# A shot from the front throws it on its back this often.
const THROWN_CHANCE := 0.5

@export var calm_eyes: Material
@export var angry_eyes: Material
@export var dead_eyes: Material
## Laid over the whole model for a moment when a shot lands.
@export var flash: StandardMaterial3D
@export var dust_scene: PackedScene
## Speeds at which these clips play unmixed.
@export var walk_speed := 1.12
@export var run_speed := 7.0
## Speed -> metres a full stride (two steps) covers, measured on the clips.
@export var strides: Dictionary[float, float] = {1.12: 1.5, 2.4: 2.1, 5.4: 4.9}
## Clips that can be played once over the others.
@export var extra_clips: Array[StringName] = []
## A boss's weak point, with something that glows. Empty for others.
@export var weak_box: Hurtbox
@export var weak_glow: Node3D
## Middle of the skull, seen from the head bone, and of the weak point, seen
## from the chest. Its x, y and z are the body's.
@export var skull := Vector3(0.0, 0.09, 0.02)
@export var weak_offset := Vector3.ZERO
## Name of the eyes' material in the model.
@export var eye_material := "ghoul_eyes"

var _tree: AnimationTree
var _speed := 0.0
var _swing_time := INF
var _swings_left := false
var _eyes := 0
var _flash: StandardMaterial3D
var _cold: Tween
var _frost: CPUParticles3D

@onready var _skeleton: Skeleton3D = $Model.find_child("Skeleton3D")
@onready var _mesh: MeshInstance3D = _skeleton.find_children("*", "MeshInstance3D", true, false)[0]
@onready var _embers: CPUParticles3D = $Embers
@onready var _chest_box: Hurtbox = $BodyHurtbox
@onready var _head_box: Hurtbox = $HeadHurtbox
@onready var _chest: int = _skeleton.find_bone("spine_02")
@onready var _head: int = _skeleton.find_bone("head")


func _ready() -> void:
	_flash = flash.duplicate()
	for i in _mesh.mesh.get_surface_count():
		if _mesh.mesh.surface_get_material(i).resource_name == eye_material:
			_eyes = i
	_make_frost()
	_build()


func _physics_process(_delta: float) -> void:
	var to_body := global_transform.affine_inverse() * _skeleton.global_transform
	var chest := to_body * _skeleton.get_bone_global_pose(_chest).origin
	_chest_box.position = Vector3(chest.x * 0.6, _chest_box.position.y, chest.z * 0.6)
	# The head bone sits at the top of the neck; the skull is above it.
	_head_box.position = to_body * (_skeleton.get_bone_global_pose(_head) * skull)
	if weak_box != null:
		weak_box.position = chest + weak_offset
		weak_glow.position = weak_box.position


func setup(config: MonsterConfig) -> void:
	_chest_box.multiplier = config.armour_multiplier
	if weak_box != null:
		weak_box.multiplier = config.weak_multiplier


func show_weak_spot(shown: bool) -> void:
	if weak_box != null and weak_glow.visible != shown:
		weak_box.set_deferred("collision_layer", 4 if shown else 0)
		weak_glow.visible = shown


func play_once(clip: StringName) -> void:
	_play(clip)


func show_mood(hunts: bool) -> void:
	_mesh.set_surface_override_material(_eyes, angry_eyes if hunts else calm_eyes)
	_swing_time = INF


func show_burning(burning: bool) -> void:
	_embers.emitting = burning


func walk(speed: float, delta: float) -> void:
	_speed = lerpf(_speed, speed, 1.0 - exp(-MIX_SPEED * delta))
	_tree.set("parameters/Move/blend_position", _speed)
	_tree.set("parameters/Pace/scale", ClipTree.pace(_speed, strides, IDLE_TIME))


## Called all through a blow. Claws go up during the windup, then come down.
func swing(time: float, _windup: float, length: float) -> void:
	if time < _swing_time:
		_swings_left = not _swings_left
		_tree.set("parameters/SwingPace/scale", SWING_LENGTH / length)
		_tree.set("parameters/Side/transition_request", "left" if _swings_left else "right")
		_play(&"Swing")
	_swing_time = time


func react(hit: Hit) -> void:
	_play(&"HeadHurt" if hit.headshot else &"Hurt")
	_blink()


func _blink() -> void:
	_mesh.material_overlay = _flash
	_flash.albedo_color.a = FLASH_ALPHA
	var tween := create_tween()
	tween.tween_property(_flash, "albedo_color:a", 0.0, FLASH_TIME)
	tween.tween_callback(func() -> void: _mesh.material_overlay = null)


## Frost lies on it for so many seconds.
func show_cold(seconds: float) -> void:
	if _cold != null:
		_cold.kill()
	_frost.emitting = true
	_cold = create_tween()
	_cold.tween_callback(func() -> void: _frost.emitting = false).set_delay(seconds)


func fall(hit: Hit) -> void:
	for hurtbox: Hurtbox in [_chest_box, _head_box]:
		hurtbox.set_deferred("collision_layer", 0)
	show_weak_spot(false)
	_mesh.set_surface_override_material(_eyes, dead_eyes)
	var from_front := hit != null and (global_basis.inverse() * hit.direction).z > 0.0
	var is_thrown := from_front and randf() < THROWN_CHANCE
	_tree.set("parameters/Life/transition_request", "thrown" if is_thrown else "dead")


## Splinters and snow where the claws hit the house.
func burst_dust(at: Vector3) -> void:
	var dust: Impact = dust_scene.instantiate()
	owner.get_parent().add_child(dust)
	dust.burst(at, global_basis.z.normalized())


func _build() -> void:
	var clips := ClipTree.new($Model.find_child("AnimationPlayer"), _skeleton)
	clips.add(&"Move", clips.strides({0.0: &"Idle", walk_speed: &"Walk", run_speed: &"Run"}))
	clips.add(&"Pace", AnimationNodeTimeScale.new(), [&"Move"])

	clips.add(&"Right", clips.clip(&"Attack"))
	clips.add(&"Left", clips.clip(&"AttackLeft"))
	var side := AnimationNodeTransition.new()
	side.add_input("right")
	side.add_input("left")
	side.allow_transition_to_self = true
	clips.add(&"Side", side, [&"Right", &"Left"])
	clips.add(&"SwingPace", AnimationNodeTimeScale.new(), [&"Side"])
	var swing_shot := AnimationNodeOneShot.new()
	swing_shot.fadein_time = 0.1
	swing_shot.fadeout_time = 0.2
	clips.add(&"Swing", swing_shot, [&"Pace", &"SwingPace"])
	var below := &"Swing"
	for extra in extra_clips:
		clips.add_shot(extra, extra, below, false, 0.12, 0.25)
		below = extra
	clips.add_shot(&"Hurt", &"HitAdd", below, true)
	clips.add_shot(&"HeadHurt", &"HitHeadAdd", &"Hurt", true)

	var life := AnimationNodeTransition.new()
	for input in ["alive", "dead", "thrown"]:
		life.add_input(input)
	life.xfade_time = 0.12
	clips.add(&"DeadClip", clips.clip(&"Death"))
	clips.add(&"ThrownClip", clips.clip(&"DeathThrown"))
	clips.add(&"Life", life, [&"HeadHurt", &"DeadClip", &"ThrownClip"])
	_tree = clips.start(&"Life")
	_tree.set("parameters/Life/transition_request", "alive")
	_tree.set("parameters/Side/transition_request", "right")


## Like the embers of a burn, but pale blue.
func _make_frost() -> void:
	_frost = _embers.duplicate()
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.7, 0.9, 1.0)
	look.emission_enabled = true
	look.emission = Color(0.35, 0.7, 1.0)
	look.emission_energy_multiplier = 1.4
	_frost.material_override = look
	_frost.gravity = Vector3(0, -1.0, 0)
	add_child(_frost)


func _play(shot: StringName) -> void:
	_tree.set("parameters/%s/request" % shot, AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)
