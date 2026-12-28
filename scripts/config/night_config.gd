class_name NightConfig
extends Resource
## Rules for winning and losing. Edit data/config/nights.tres. How many
## monsters attack each night is in villa.tres.

@export var nights_to_win := 7
## Seconds between the last blow and the end screen.
@export var end_delay := 2.0

@export_group("Testing")
## N starts the night attack at once. Turn off for the finished game.
@export var attack_key_enabled := true
## Metres from the house where N puts the first and the last group.
@export var attack_key_distance := Vector2(30.0, 60.0)
