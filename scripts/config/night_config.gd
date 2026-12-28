class_name NightConfig
extends Resource
## Rules for winning and losing. Edit data/config/nights.tres. Who
## attacks each night is in data/nights/.

@export var nights_to_win := 7
## Seconds between the last blow and the end screen.
@export var end_delay := 2.0

@export_group("Testing")
## Metres from the house where N puts the first and the last group.
@export var attack_key_distance := Vector2(30.0, 60.0)
