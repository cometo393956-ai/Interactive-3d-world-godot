class_name VampireLord
extends Vampire
## The boss of the last night. Now and then he stops to feed and heals. For
## a while afterwards his heart glows through his chest: the place to hit.
## He throws blood at Alex when he cannot reach him.

const CAST_DELAY := 0.35
const HAND := Vector3(0.35, 1.75, -0.7)

@export var bolt_scene: PackedScene

var _feed_wait := 0.0
var _feed_left := 0.0
var _heart_left := 0.0
var _cast_wait := 3.0


func _ready() -> void:
	super()
	_feed_wait = config.feed_pause * 0.6


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_heart_left -= delta
	_body.show_weak_spot(_heart_left > 0.0)
	if is_feeding():
		_feed(delta)
		return
	if clock.is_night():
		_feed_wait -= delta
	if _feed_wait <= 0.0 and state in [State.CHASE, State.MARCH, State.ALERT] and is_on_floor():
		_feed_left = config.feed_time
		_voice.say(&"feed")
		_body.play_once(&"Feed")
		return
	super(delta)
	_cast_wait -= delta
	if _cast_wait <= 0.0 and state in [State.CHASE, State.MARCH, State.TREE, State.ALERT] and _can_cast():
		_cast_wait = config.shot_pause
		_cast()


func is_feeding() -> bool:
	return _feed_left > 0.0


func shows_heart() -> bool:
	return _heart_left > 0.0


func _feed(delta: float) -> void:
	_feed_left -= delta
	_stagger = 0.0
	_agent.velocity = Vector3.ZERO
	velocity = Vector3(0.0, velocity.y - GRAVITY * delta, 0.0)
	move_and_slide()
	_body.walk(0.0, delta)
	if _feed_left <= 0.0:
		health.heal(config.feed_heals)
		_feed_wait = config.feed_pause
		_heart_left = config.weak_time


func _strike_player() -> void:
	super()
	_heart_left = maxf(_heart_left, config.weak_time * 0.5)


## Alex is in the open, but too far away or too high to claw at.
func _can_cast() -> bool:
	if player.is_dead() or not clock.is_night() or house.is_inside(player.global_position):
		return false
	var gap := global_position.distance_to(player.global_position)
	return gap > config.attack_range + 2.0 and gap < config.shot_range and _has_clear_line()


func _cast() -> void:
	_body.play_once(&"Cast")
	await get_tree().create_timer(CAST_DELAY, false, true).timeout
	if state == State.DEAD:
		return
	var bolt: Missile = bolt_scene.instantiate()
	get_parent().add_child(bolt)
	bolt.launch(self, to_global(HAND), player.eye_position() + Vector3.DOWN * 0.45, null)
