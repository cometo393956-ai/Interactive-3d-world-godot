extends OmniLight3D
## Makes a light waver like a fire.

@export var depth := 0.25
@export var speed := 7.0

var _time := randf() * 100.0

@onready var _energy := light_energy


func _process(delta: float) -> void:
	_time += delta * speed
	var wave := sin(_time) * 0.5 + sin(_time * 2.3 + 1.0) * 0.3 + sin(_time * 4.1) * 0.2
	light_energy = _energy * (1.0 + wave * depth)
