class_name Health
extends Node
## Hit points with burning, for Alex, monsters, targets and the house.

signal damaged(hit: Hit)
signal burning_changed(burning: bool)
## Sent once per life, with the last hit received. Null after plain damage.
signal died(hit: Hit)

var max_health := 100.0
var current := 100.0
## Its owner has not noticed Alex, so shots get the stealth bonus.
var unaware := false

var _last_hit: Hit
var _burn_left := 0.0


func setup(amount: float) -> void:
	max_health = amount
	revive()


func revive() -> void:
	current = max_health
	_stop_burning()


func is_dead() -> bool:
	return current <= 0.0


func is_burning() -> bool:
	return _burn_left > 0.0


func apply_hit(hit: Hit) -> void:
	if is_dead():
		return
	_last_hit = hit
	if hit.burn_duration > 0.0:
		var was_burning := is_burning()
		_burn_left = hit.burn_duration
		if not was_burning:
			burning_changed.emit(true)
	damaged.emit(hit)
	_lose(hit.damage)


## Plain damage without a hit, for walls and doors.
func lose(amount: float) -> void:
	if not is_dead():
		_lose(amount)


func heal(amount: float) -> void:
	if not is_dead():
		current = minf(current + amount, max_health)


func _physics_process(delta: float) -> void:
	if not is_burning():
		return
	var step := minf(delta, _burn_left)
	_burn_left -= step
	_lose(_last_hit.burn_damage_per_second * step)
	if _burn_left <= 0.0 and not is_dead():
		_stop_burning()


func _lose(amount: float) -> void:
	current = maxf(current - amount, 0.0)
	if is_dead():
		_stop_burning()
		died.emit(_last_hit)


func _stop_burning() -> void:
	_burn_left = 0.0
	burning_changed.emit(false)
