class_name BatBody
extends MonsterBody
## How a bat looks: its wing beats, how it leans into its flight, and the
## glowing spot on the Giant Bat's chest.

const BEAT := 1.3
const LEAN := deg_to_rad(38.0)

## Empty for a bat without a weak point.
@export var weak_box: Hurtbox
@export var weak_glow: Node3D

var _anim: AnimationPlayer
var _pitch := 0.0
var _shake := 0.0

@onready var _model: Node3D = $Model


func _ready() -> void:
	_flash = flash.duplicate()
	_anim = _model.find_child("AnimationPlayer")
	for clip: StringName in [&"Flying", &"Attack", &"Idle"]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_anim.play(&"Flying")
	_anim.seek(randf() * 0.3)
	_make_frost()
	show_chest(false)


func _physics_process(_delta: float) -> void:
	pass


func show_mood(_hunts: bool) -> void:
	pass


func walk(speed: float, _delta: float) -> void:
	if _anim.current_animation == &"Flying":
		_anim.speed_scale = BEAT * lerpf(0.8, 1.35, clampf(speed / 10.0, 0.0, 1.0)) / sqrt(owner.span)


func lean(velocity: Vector3, delta: float) -> void:
	var goal := clampf(velocity.y * 0.06, -LEAN, LEAN)
	_pitch = lerpf(_pitch, goal, 1.0 - exp(-5.0 * delta))
	rotation.x = _pitch


## share: 0 at the start of the windup, 1 when it dives.
func draw_back(share: float) -> void:
	rotation.x = lerpf(_pitch, LEAN * 1.3, share)
	_pitch = rotation.x


func show_chest(shown: bool) -> void:
	if weak_box != null:
		weak_box.set_deferred("collision_layer", 4 if shown else 0)
		weak_glow.visible = shown


func swing(_time: float, _windup: float, _length: float) -> void:
	_anim.speed_scale = 1.0
	_anim.play(&"Attack", 0.05)
	_anim.queue(&"Flying")
	_anim.get_animation(&"Attack").loop_mode = Animation.LOOP_NONE


func react(_hit: Hit) -> void:
	_blink()


func fall(_hit: Hit) -> void:
	for hurtbox: Hurtbox in [_chest_box, _head_box]:
		hurtbox.set_deferred("collision_layer", 0)
	show_chest(false)
	_anim.speed_scale = 0.7 / sqrt(owner.span)
	_anim.clear_queue()
	_anim.play(&"Die", 0.1)


func lie_still() -> void:
	rotation.x = 0.0
	burst_dust(global_position)
