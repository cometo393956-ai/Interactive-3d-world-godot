class_name SchoolPortal
extends Node3D
## The way back to the magic school. It is locked until the exam is passed.

signal spoke(text: String)

@export var ground: TestGround
@export_multiline var locked_words := "Locked. Miss Lucy opens it when the seven nights are over."
@export_multiline var passed_words := "The way home is open now, but this land still needs you."


func _ready() -> void:
	if Sounds.is_mute:
		$Hum.stop()
	position.y = ground.height_at(position.x, position.z)
	var use: Interactable = $Use
	use.prompt = "Look at the portal to the magic school"
	use.used.connect(func() -> void: spoke.emit(passed_words if Game.mode == Game.Mode.FREE_ROAM else locked_words))
	$Chains.visible = Game.mode == Game.Mode.STORY
	($Sheet.material_override as ShaderMaterial).set_shader_parameter("power", 0.25 if Game.mode == Game.Mode.STORY else 0.9)
