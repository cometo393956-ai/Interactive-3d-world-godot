class_name Trap
extends Node3D
## A trap on the snow. The first monster that steps on it sets it off, and
## it hurts everything close by. Alex can pick it up again while it is new.

signal went_off(victims: int)
signal used_up

const MONSTER_MASK := 8
const LOOK_INTERVAL := 0.1
const HEIGHT := 1.6

@export var look: TrapLook

var config: TrapConfig
var uses_left := 0
## The way Alex faced when he put it down.
var turn := 0.0

var _look_left := 0.0
var _rearm_left := 0.0
var _query := PhysicsShapeQueryParameters3D.new()

@onready var pick_up: Interactable = $PickUp


func _ready() -> void:
	var reach := CylinderShape3D.new()
	reach.height = HEIGHT
	_query.shape = reach
	_query.collision_mask = MONSTER_MASK
	_query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * HEIGHT * 0.5)
	if uses_left == 0:
		uses_left = config.uses
	pick_up.prompt = "Pick up the %s" % config.title.to_lower()
	look.show_ready(true)


func _physics_process(delta: float) -> void:
	if _rearm_left > 0.0:
		_rearm_left -= delta
		if _rearm_left <= 0.0:
			look.show_ready(true)
		return
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = LOOK_INTERVAL
	if not _bodies_within(config.trigger_radius).is_empty():
		_go_off()


func _bodies_within(radius: float) -> Array[Monster]:
	(_query.shape as CylinderShape3D).radius = radius
	var found: Array[Monster] = []
	for result in get_world_3d().direct_space_state.intersect_shape(_query, 12):
		var monster := result.collider as Monster
		if monster != null and not monster.health.is_dead() and not monster.config.floats:
			found.append(monster)
	return found


func _go_off() -> void:
	uses_left -= 1
	_rearm_left = config.rearm_time
	var victims := _bodies_within(config.harm_radius)
	for monster in victims:
		var hit := Hit.new()
		hit.damage = config.damage
		hit.position = monster.global_position + Vector3.UP
		hit.direction = Vector3.UP
		hit.slow_scale = config.slow_scale
		hit.slow_seconds = config.slow_seconds
		hit.from_alex = false
		monster.take_hit(hit)
	look.go_off()
	pick_up.prompt = ""
	went_off.emit(victims.size())
	if uses_left <= 0:
		set_physics_process(false)
		used_up.emit()
		await get_tree().create_timer(config.rearm_time, false, true).timeout
		queue_free()
