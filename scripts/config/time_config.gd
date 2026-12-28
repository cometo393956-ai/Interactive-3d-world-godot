class_name TimeConfig
extends Resource
## Length of a day and when its parts begin. Edit data/config/time.tres.

## Real minutes for 24 game hours.
@export var real_minutes_per_day := 30.0
@export var start_hour := 8.0

@export_group("Phases")
@export var day_starts := 6.0
@export var evening_starts := 18.0
@export var night_starts := 20.0

@export_group("Testing")
## T skips to the next part of the day. Turn off for the finished game.
@export var skip_key_enabled := true
## Hours the skip lands on: day, evening, night.
@export var skip_hours := Vector3(8.0, 18.0, 20.0)
