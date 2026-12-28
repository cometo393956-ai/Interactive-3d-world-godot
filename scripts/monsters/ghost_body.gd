class_name GhostBody
extends MonsterBody
## A see-through body that fades in at dusk, glows when it is hit and melts
## away when it is beaten.

const MELT_TIME := 1.6

@export var shader: Shader

var _shown: Tween


func _ready() -> void:
	super()
	for i in _mesh.mesh.get_surface_count():
		var old: BaseMaterial3D = _mesh.mesh.surface_get_material(i)
		var look := ShaderMaterial.new()
		look.shader = shader
		if old.albedo_texture != null:
			look.set_shader_parameter("look", old.albedo_texture)
		look.set_shader_parameter("cutout", 1.0 if old.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
		look.set_shader_parameter("body", 0.8 if i == _eyes else 0.62)
		if i == _eyes:
			look.set_shader_parameter("rim", Color(0.9, 0.6, 1.0))
			look.set_shader_parameter("glow", 5.0)
		_mesh.set_surface_override_material(i, look)
	_mesh.set_instance_shader_parameter(&"fade", 1.0)
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func show_mood(_hunts: bool) -> void:
	_swing_time = INF


func _blink() -> void:
	if _shown != null:
		_shown.kill()
	_shown = create_tween()
	_shown.tween_method(func(share: float) -> void: _mesh.set_instance_shader_parameter(&"flash", share), 0.8, 0.0, FLASH_TIME)


func fall(_hit: Hit) -> void:
	for hurtbox: Hurtbox in [_chest_box, _head_box]:
		hurtbox.set_deferred("collision_layer", 0)
	var melt := create_tween().set_parallel()
	melt.tween_method(func(share: float) -> void: _mesh.set_instance_shader_parameter(&"fade", share), 1.0, 0.0, MELT_TIME)
	melt.tween_property(self, "position:y", 1.6, MELT_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	$Light.hide()
