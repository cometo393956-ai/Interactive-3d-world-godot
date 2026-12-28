class_name Vampire
extends Monster
## Fast. It rushes at Alex in short bursts, and heals itself with every blow
## that lands.

const DASH_GAP := Vector2(4.5, 13.0)

var _dash_left := 0.0
var _dash_wait := 0.0


func _physics_process(delta: float) -> void:
	_dash_left -= delta
	_dash_wait -= delta
	super(delta)


func is_dashing() -> bool:
	return _dash_left > 0.0


func speed_scale() -> float:
	return super() * (config.dash_scale if is_dashing() else 1.0)


func _chase(delta: float) -> void:
	super(delta)
	if state != State.CHASE or _dash_wait > 0.0 or not _sees_player:
		return
	var gap := _flat(player.global_position - global_position).length()
	if gap > DASH_GAP.x and gap < DASH_GAP.y:
		_dash_left = config.dash_time
		_dash_wait = config.dash_pause * randf_range(0.8, 1.3)
		_body.burst_dust(global_position + Vector3.UP * 0.8)
		Sounds.play_at("world/rush", global_position)


func _strike_player() -> void:
	super()
	health.heal(config.heals_per_blow)
