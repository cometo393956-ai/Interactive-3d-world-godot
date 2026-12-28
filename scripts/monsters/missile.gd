class_name Missile
extends Node3D
## Something a monster throws: a ghost's wisp or the Vampire Lord's blood. It
## flies straight, so Alex can step aside.

const MASK := 1 | 2 # world, player
const LONGEST := 5.0
const FADE := 0.25
# It counts as a hit on the house when it lands this close to its target.
const NEAR_SPOT := 2.5

@export var burst: CPUParticles3D
@export var glow: Node3D

var _velocity := Vector3.ZERO
var _from: Monster
var _spot: Marker3D
var _damage := 0.0
var _house_damage := 0.0
var _push := 0.0
var _left := LONGEST
var _is_done := false


## spot: the part of the house it is meant for, or null when it is for Alex.
func launch(from: Monster, start: Vector3, target: Vector3, spot: Marker3D) -> void:
	_from = from
	_spot = spot
	_damage = from.config.attack_damage * from.strength
	_house_damage = from.config.house_damage * from.strength
	_push = from.config.attack_push
	global_position = start
	reset_physics_interpolation()
	_velocity = (target - start).normalized() * from.config.shot_speed
	Sounds.play_at("world/wisp", start)


func _physics_process(delta: float) -> void:
	if _is_done:
		return
	_left -= delta
	var to := global_position + _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, to, MASK)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() and _left > 0.0:
		global_position = to
		return
	if not hit.is_empty():
		global_position = hit.position
		_land(hit.collider)
	_vanish()


func _land(on: Object) -> void:
	if on is Player:
		var hit := Hit.new()
		hit.damage = _damage
		hit.position = global_position
		hit.direction = Vector3(_velocity.x, 0.0, _velocity.z).normalized()
		hit.push = _push
		(on as Player).take_hit(hit)
	elif _spot != null and is_instance_valid(_from) and global_position.distance_to(_spot.global_position) < NEAR_SPOT:
		_from.house.strike(_house_damage, global_position)


func _vanish() -> void:
	_is_done = true
	Sounds.play_at("world/wisp_hit", global_position)
	glow.hide()
	burst.restart()
	await get_tree().create_timer(burst.lifetime + FADE, false, true).timeout
	queue_free()
