class_name Raven
extends Animal
## A bird. It sits on the snow until somebody scares it, then flies off and
## comes down again somewhere else. A shot in the air brings it down.

const HEIGHT := Vector2(7.0, 13.0)
const LAND_GAP := 10.0
const CLIMB := 5.0

var _height := 0.0


func _enter_run() -> void:
	var was_flying := state == State.RUN
	super()
	_left = 40.0
	if not was_flying:
		_height = randf_range(HEIGHT.x, HEIGHT.y)
		velocity += Vector3.UP * 3.0


func _play(clip: StringName, speed: float) -> void:
	if clip == &"Run":
		super(&"Fly", 1.6)
	elif clip != &"Die": # It has no such clip: _on_died turns it on its back.
		super(clip, speed)


## It only sits or hops a little.
func _walk() -> void:
	_rest()


func _go(speed: float, delta: float) -> void:
	if state != State.RUN:
		super(0.0, delta)
		return
	var gap := _gap_to_goal()
	var low := ground.height_at(global_position.x, global_position.z)
	var high := low + _height * clampf((gap - 1.0) / LAND_GAP, 0.0, 1.0)
	var way := _goal - global_position
	way = Vector3(way.x, 0.0, way.z).normalized() * speed * clampf(gap / 6.0, 0.25, 1.0)
	way.y = clampf(high - global_position.y, -1.0, 1.0) * CLIMB
	velocity = velocity.move_toward(way, config.acceleration * delta)
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-config.turn_speed * delta))
	_model.rotation.x = lerp_angle(_model.rotation.x, clampf(-velocity.y * 0.06, -0.4, 0.4), 1.0 - exp(-4.0 * delta))
	if get_slide_collision_count() > 0 and gap > LAND_GAP:
		_height += 8.0 * delta


func _rest() -> void:
	super()
	_model.rotation.x = 0.0


func _on_died(hit: Hit) -> void:
	super(hit)
	_play(&"Idle", 0.0)
	_model.rotation.z = PI * 0.92
	_model.position.y = 0.16
