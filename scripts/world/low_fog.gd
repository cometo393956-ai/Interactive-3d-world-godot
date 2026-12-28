class_name LowFog
extends Node3D
## Purple fog that hugs the ground around the villa. Close by it is real fog
## that light shines through; from afar, where that ends, soft sheets of mist
## stand in for it.

const SHEETS := 30
const SEED := 5

## Where the sheets of mist show, in metres from the eye: with real fog close
## by, and on low graphics without it.
@export var far_sheets := Vector2(22, 55)
@export var near_sheets := Vector2(7, 24)
@export var size := Vector3(66, 8, 66)

## 0 none, 1 the thickest.
var thickness := 0.0

@onready var _volume: FogVolume = $Volume
@onready var _mist: MultiMeshInstance3D = $Mist
@onready var _fog_look: ShaderMaterial = _volume.material
@onready var _mist_look: ShaderMaterial = _mist.multimesh.mesh.surface_get_material(0)


func _ready() -> void:
	add_to_group(Graphics.GROUP)
	use_graphics(Graphics.level())
	_volume.size = size
	_volume.position.y = size.y * 0.5 - 1.0
	var chance := RandomNumberGenerator.new()
	chance.seed = SEED
	_mist.multimesh.instance_count = SHEETS
	for i in SHEETS:
		# Two rings: one inside the walls, one just outside them.
		var angle := TAU * i / SHEETS * 2.0 + chance.randf_range(-0.15, 0.15)
		var reach := size.x * (0.27 if i < SHEETS / 2 else 0.43) + chance.randf_range(-3.0, 3.0)
		var spot := Vector3(sin(angle) * reach, chance.randf_range(1.2, 2.0), cos(angle) * reach)
		_mist.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot))


func use_graphics(level: GraphicsConfig) -> void:
	_mist_look.set_shader_parameter("nears", far_sheets if level.thick_fog else near_sheets)


## daylight: how bright the air is, from 0 to about 1.
func set_thickness(amount: float, daylight: float) -> void:
	thickness = amount
	_fog_look.set_shader_parameter("thickness", amount)
	_mist_look.set_shader_parameter("thickness", amount)
	_mist_look.set_shader_parameter("daylight", daylight)
