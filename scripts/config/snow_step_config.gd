class_name SnowStepConfig
extends Resource
## What Alex's steps do to the snow. Edit data/config/snow_steps.tres.

@export_group("Footprints")
## Seconds until a footprint has filled with snow again.
@export var print_life := 45.0
## The oldest print goes when there are more than this.
@export var max_prints := 220

@export_group("Snow thrown up")
## Puffs of fine snow and flying clumps for each step.
@export var walk_puffs := 5
@export var walk_clumps := 2
@export var run_puffs := 11
@export var run_clumps := 16
## From this speed on, steps count as running.
@export var run_speed := 5.0
## For a landing from an ordinary jump. Longer falls throw up more.
@export var land_puffs := 34
@export var land_clumps := 44
## Falling slower than this is no landing.
@export var land_speed := 3.0

@export_group("Sound")
@export var walk_volume_db := -13.0
@export var run_volume_db := -8.0
@export var sneak_volume_db := -22.0
@export var land_volume_db := -6.0
