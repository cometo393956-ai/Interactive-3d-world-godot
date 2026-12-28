class_name SkyConfig
extends Resource
## How the world looks through the day. Edit data/config/sky.tres.
## Gradients run from midnight (0) to midnight (1); curves use hours, 0 to 24.

@export_group("Sun and moon")
@export var sunrise := 5.5
@export var sunset := 19.6
## Highest angle above the horizon, in degrees.
@export var sun_height := 42.0
@export var moon_height := 50.0
@export var sun_color: Gradient
@export var sun_energy: Curve
@export var moon_energy: Curve

@export_group("Sky")
@export var sky_top: Gradient
@export var sky_horizon: Gradient
@export var ambient_energy: Curve

@export_group("Fog")
## Thin haze that hides the distance.
@export var haze_density: Curve
## Thick fog that light shines through.
@export var fog_density: Curve
## Purple fog that lies low around the villa. 1 is as thick as it gets.
@export var villa_fog: Curve

@export_group("Snowfall")
## 0 is clear air, 1 is every flake.
@export var snowfall: Curve

@export_group("House")
@export var window_glow: Curve
