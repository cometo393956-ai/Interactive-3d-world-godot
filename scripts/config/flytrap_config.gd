class_name FlytrapConfig
extends Resource
## The giant flytraps: where they grow and how dangerous they are. Edit
## data/config/flytraps.tres.

## Where they stand (x, z). Most are near the villa.
@export var places := PackedVector2Array()
## Smallest and largest, compared with the model, which is 2.5 m tall.
@export var sizes := Vector2(0.9, 1.15)
@export var max_health := 150.0

@export_group("Senses")
## It opens up when anyone comes this close, as a warning.
@export var warn_range := 7.0
## It bites anyone closer than this.
@export var bite_range := 3.0
## Seconds after the last visitor, or the last shot, until it shuts again.
@export var calm_time := 3.0

@export_group("Bite")
## Seconds from drawing back its head to the bite: the time to get away.
@export var windup_time := 0.45
## Seconds from one bite to the next.
@export var cooldown := 1.7
@export var damage := 24.0
## Damage to monsters and animals.
@export var prey_damage := 45.0
@export var push := 5.0
