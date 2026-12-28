class_name MonsterPortal
extends StaticBody3D
## Where the villa's monsters come from. Alex can break it by day; then fewer
## attack that night. The next morning it is whole again.

const FLICKER := 0.3

var _keeper: Dens
var _hurt := 0.0

@onready var health: Health = $Health
@onready var _sheet: MeshInstance3D = $Sheet
@onready var _glow: OmniLight3D = $Glow
@onready var _look: ShaderMaterial = _sheet.material_override.duplicate()
@onready var _energy := _glow.light_energy


func setup(keeper: Dens) -> void:
	_keeper = keeper


func _ready() -> void:
	if Sounds.is_mute:
		$Hum.stop()
	_sheet.material_override = _look
	health.setup(_keeper.config.portal_health)
	health.damaged.connect(func(_hit: Hit) -> void:
		_hurt = FLICKER
		Sounds.play_at("world/portal_hit", global_position))
	health.died.connect(func(_hit: Hit) -> void: _break())
	if _keeper.is_portal_broken():
		health.current = 0.0
		_go_out()


func _process(delta: float) -> void:
	_hurt = maxf(_hurt - delta, 0.0)
	var power := lerpf(0.35, 1.0, health.current / health.max_health)
	if _hurt > 0.0:
		power *= randf_range(0.5, 1.6)
	_look.set_shader_parameter("power", power)
	_glow.light_energy = _energy * power


## A blast or something else that is not a pellet.
func take_hit(hit: Hit) -> void:
	health.apply_hit(hit)


func _break() -> void:
	_keeper.break_portal()
	$Burst.restart()
	Sounds.play_at("world/portal_break", global_position)
	_go_out()


func _go_out() -> void:
	set_process(false)
	_sheet.hide()
	_glow.hide()
	$Hum.stop()
	collision_layer = 0
	$Hurtbox.set_deferred("collision_layer", 0)
