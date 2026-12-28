class_name TargetConfig
extends Resource
## Balance values for a practice target. Files are in data/targets/.

@export var max_health := 100.0
## Seconds on the ground before it stands up again.
@export var reset_time := 3.0
## Metres it slides to each side. 0 stands still.
@export var move_distance := 0.0
@export var move_speed := 2.0
