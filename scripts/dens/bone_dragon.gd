class_name BoneDragon
extends DenMonster
## The dragon that guards the Rune Launcher. Close by it bites; from farther
## away it breathes blue fire, and a rock between them keeps Alex safe.

enum Move { BITE, BREATHE, ROAR }

const ROAR_TIME := 2.2
const BREATH_FROM := 1.05
const BREATH_TO := 2.55
const BREATH_LENGTH := 3.0
const BREATH_TICK := 0.25

## Damage of a breath each second, and its reach and half angle.
@export var breath_damage := 26.0
@export var breath_reach := 15.0
@export var breath_angle := 16.0
@export var breath_pause := 6.0

var _what := Move.BITE
var _pause := 0.0
var _tick := 0.0
var _aim := Vector3.FORWARD

@onready var _skeleton: Skeleton3D = $Model.find_child("Skeleton3D")
@onready var _mouth: Node3D = $Mouth
@onready var _fire: GPUParticles3D = $Mouth/Fire
@onready var _glow: OmniLight3D = $Mouth/Glow
@onready var _head_box: Hurtbox = $HeadHurtbox
@onready var _head := _skeleton.find_bone("head")


func _physics_process(delta: float) -> void:
	super(delta)
	_pause -= delta
	var head := global_transform.affine_inverse() * _skeleton.global_transform * _skeleton.get_bone_global_pose(_head)
	_head_box.position = head.origin + _model.basis.z * 0.45
	_mouth.position = head.origin + _model.basis.z * 0.8
	var burns := state == State.ATTACK and _what == Move.BREATHE and _timer > BREATH_FROM and _timer < BREATH_TO
	_fire.emitting = burns
	_glow.light_energy = move_toward(_glow.light_energy, 5.0 if burns else 0.0, delta * 14.0)
	if burns:
		_burn(delta)


func wake() -> void:
	var was_calm := not is_hunting() and state != State.DEAD
	super()
	if was_calm:
		_what = Move.ROAR
		_pause = breath_pause * 0.5
		state = State.ATTACK
		_timer = 0.0
		_play(&"Roar", 1.0)


func _hunt() -> Vector3:
	if player.is_dead():
		_rest()
		return Vector3.ZERO
	var gap := global_position.distance_to(player.global_position)
	if _pause <= 0.0 and gap < breath_reach * 0.85 and gap > config.attack_range and _sees_player():
		_what = Move.BREATHE
		_pause = breath_pause + BREATH_LENGTH
		state = State.ATTACK
		_timer = 0.0
		_play(&"Breathe", 1.0)
		_voice.say(&"breath")
		return Vector3.ZERO
	_what = Move.BITE
	return super()


func _attack() -> void:
	match _what:
		Move.BITE: super()
		Move.ROAR:
			if _timer >= ROAR_TIME:
				_enter(State.HUNT)
		Move.BREATHE:
			if _timer < BREATH_FROM:
				_aim = (player.global_position + Vector3.UP * 0.9 - _mouth.global_position).normalized()
			if _timer >= BREATH_LENGTH:
				_enter(State.HUNT)


## The jet follows Alex slowly, so he can run out of it.
func _burn(delta: float) -> void:
	var chest := player.global_position + Vector3.UP * 0.9
	var way := chest - _mouth.global_position
	_aim = _aim.slerp(way.normalized(), 1.0 - exp(-1.3 * delta)).normalized()
	_fire.global_basis = Basis.looking_at(_aim, Vector3.UP if absf(_aim.y) < 0.98 else Vector3.RIGHT)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = BREATH_TICK
	if way.length() > breath_reach or _aim.angle_to(way) > deg_to_rad(breath_angle):
		return
	var query := PhysicsRayQueryParameters3D.create(_mouth.global_position, chest, WORLD_MASK)
	if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		var hit := Hit.new()
		hit.damage = breath_damage * BREATH_TICK * strength
		hit.position = chest
		hit.direction = _flat(way).normalized()
		player.take_hit(hit)
