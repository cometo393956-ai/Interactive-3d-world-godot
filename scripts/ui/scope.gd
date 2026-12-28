class_name Scope
extends ColorRect
## The view through the Longrifle's scope: a round glass in a dark tube.

var player: Player


func _process(_delta: float) -> void:
	visible = player != null and player.is_scoped()
	if visible:
		(material as ShaderMaterial).set_shader_parameter("shape", size.x / size.y)
