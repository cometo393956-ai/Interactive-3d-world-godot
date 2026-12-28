class_name TrapConfig
extends Resource
## A trap Alex can put on the snow. One file per kind in data/traps/.

@export var id: StringName
@export var title := "Trap"
@export var scene: PackedScene
## Metres around it where a monster sets it off, and where it does harm.
@export var trigger_radius := 0.9
@export var harm_radius := 1.2
@export var damage := 100.0
## How often it works before it is used up.
@export var uses := 3
## Seconds until it is ready again.
@export var rearm_time := 2.5
@export var slow_scale := 1.0
@export var slow_seconds := 0.0
