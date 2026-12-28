class_name WeatherConfig
extends Resource
## What fog, a blizzard and the blood moon do. Edit data/config/weather.tres.

## Hour of the evening from which fog and storm gather.
@export var gathers_at := 19.0
## Seconds until they are at full strength, or gone.
@export var fade_time := 20.0

## Fog and driven snow catch the light: the air turns this colour.
@export var air_color := Color(0.2, 0.25, 0.34)

@export_group("Fog")
## Added to the haze.
@export var fog_haze := 0.028
## How far monsters see, compared with a clear night.
@export var fog_sight := 0.75

@export_group("Blizzard")
@export var storm_haze := 0.05
@export var storm_wind := Vector3(-9.0, -2.0, 3.0)
@export var storm_sight := 0.6

@export_group("Blood moon")
@export var moon_color := Color(1.0, 0.16, 0.1)
@export var sky_color := Color(0.07, 0.008, 0.014)
@export var horizon_color := Color(0.2, 0.035, 0.05)
## Speed of all monsters, compared with a normal night.
@export var haste := 1.25
