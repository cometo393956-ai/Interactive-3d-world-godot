class_name PumpkinConfig
extends Resource
## How pumpkins take a beating. Edit data/config/pumpkin.tres.

## This shot breaks it. The ones before leave a hole each (at most 2 do).
@export var shots_to_break := 3
@export var hole_radius := 0.05
## The shot comes out at the back through a bigger hole.
@export var exit_radius := 0.065

@export_group("Breaking")
@export var piece_speed := 2.6
## Share of the shot's own direction in the way the pieces fly.
@export var shot_push := 1.8
## Bits of pulp and seeds thrown out by one shot, and by breaking.
@export var shot_bits := 14
@export var break_bits := 70
## Seconds until the pieces lie still for good.
@export var settle_time := 5.0
