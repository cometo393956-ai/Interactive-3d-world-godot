class_name StoneBrute
extends Monster
## A giant of stone. It walks to the house and smashes it. Its front is hard,
## but crystals glow in its back. The ground shakes when it strikes.

const SHAKE_RANGE := 22.0
const SHAKE := 3.0


## It is after the house. Shots only turn it when Alex is close.
func alert() -> void:
	if state == State.DEAD or global_position.distance_to(player.global_position) < config.lose_range:
		super()


func _strike_house() -> void:
	super()
	_shake_ground()


func _strike_player() -> void:
	super()
	_shake_ground()


func _shake_ground() -> void:
	var ahead := global_position - global_basis.z * config.attack_range * 0.7
	_body.burst_dust(ahead + Vector3.UP * 0.3)
	_body.burst_dust(ahead + Vector3.UP * 1.6)
	var gap := global_position.distance_to(player.global_position)
	if gap < SHAKE_RANGE:
		player.jolt(SHAKE * (1.0 - gap / SHAKE_RANGE))
