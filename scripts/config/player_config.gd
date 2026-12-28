class_name PlayerConfig
extends Resource
## Balance values for Alex's movement and camera. Edit data/config/player.tres.

@export_group("Movement")
@export var walk_speed := 4.0
@export var sprint_speed := 7.0
@export var crouch_speed := 2.0
@export var aim_speed := 2.6
@export var ground_acceleration := 40.0
@export var air_acceleration := 10.0
@export var jump_height := 1.1
@export var gravity := 20.0
@export var turn_speed := 12.0

@export_group("Health")
@export var max_health := 100.0
## Seconds without a blow before he starts to recover.
@export var recovery_delay := 6.0
## Health regained per second after that. Sleeping heals him fully.
@export var recovery_speed := 2.0

@export_group("Dodge")
@export var dodge_speed := 11.0
@export var dodge_time := 0.22
## Seconds from one dodge to the next.
@export var dodge_cooldown := 0.9

@export_group("Body")
@export var stand_height := 1.8
@export var crouch_height := 1.1
@export var crouch_transition_speed := 10.0

@export_group("Camera")
## Degrees turned per pixel of mouse movement.
@export var mouse_sensitivity := 0.12
@export var min_pitch := -70.0
@export var max_pitch := 60.0
@export var camera_distance := 3.6
@export var shoulder_offset := 0.45
## Camera pivot below the top of the head.
@export var pivot_below_head := 0.15
@export var camera_radius := 0.2
@export var camera_return_speed := 6.0
@export var field_of_view := 70.0

@export_group("Aiming")
## Seconds to go between third and first person.
@export var aim_time := 0.16
## Mouse speed while aiming, compared with exploring.
@export var aim_sensitivity_scale := 0.6

@export_group("In a tree")
## Seconds to climb up or down.
@export var climb_time := 3.0
## He steps down this far from the trunk.
@export var climb_gap := 0.6
## On the branch, compared with the ground: recoil, how much the gun lags
## behind the view, field of view while aiming, and mouse speed while aiming.
@export var tree_recoil := 0.45
@export var tree_sway := 0.2
@export var tree_zoom := 0.68
@export var tree_sensitivity := 0.7
## Degrees he can look down there, to shoot at the foot of the trunk.
@export var tree_min_pitch := -88.0
## When monsters shake him off.
@export var fall_damage := 20.0

@export_group("Hip fire")
## How fast Alex turns to the crosshair when he fires from the hip.
@export var hip_turn_speed := 25.0
## Seconds he keeps facing it after the last shot.
@export var hip_hold_time := 0.6
