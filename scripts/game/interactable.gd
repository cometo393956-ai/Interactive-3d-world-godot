class_name Interactable
extends Node3D
## Something Alex can use with E when he stands close: a door, a bed. Its
## owner sets the text and listens to `used`.

signal used

const GROUP := &"interactable"
# Things on another floor are out of reach.
const REACH_HEIGHT := 1.5

@export var radius := 1.6

## Shown on screen while Alex is close. Empty means nothing to use.
var prompt := ""
## False shows the prompt only as information.
var is_usable := true


func _ready() -> void:
	add_to_group(GROUP)


## Distance from a point, or INF when it is out of reach.
func distance_from(point: Vector3) -> float:
	var gap := point - global_position
	var flat := Vector2(gap.x, gap.z).length()
	return flat if flat <= radius and absf(gap.y) < REACH_HEIGHT else INF
