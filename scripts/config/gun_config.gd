class_name GunConfig
extends Resource
## Everything that makes one gun different from another. One file per gun in
## data/guns/.

@export var display_name := "Gun"
## Placeholder or real model. It points along -Z and has a "Muzzle" marker.
@export var model: PackedScene

@export_group("Damage")
@export var damage := 22.0
@export var headshot_multiplier := 2.0
## For shots at a monster that has not noticed Alex.
@export var stealth_multiplier := 1.5
@export var max_range := 220.0
## Fire damage after a hit. A new hit restarts the burn; burns do not add up.
@export var burn_damage_per_second := 6.0
@export var burn_duration := 3.0

@export_group("Firing")
@export var shots_per_second := 5.0
@export var magazine_size := 12
@export var reload_time := 1.6

@export_group("Feel")
@export var aim_field_of_view := 52.0
## Degrees the view jumps per shot.
@export var recoil_up := 1.3
@export var recoil_side := 0.45
@export var recoil_recovery := 9.0

@export_group("Hip fire")
## A shot lands anywhere within this many degrees of the crosshair's centre.
@export var hip_spread := 2.5
@export var hip_recoil_multiplier := 1.7

@export_group("Model")
## Metres the gun model jumps back per shot.
@export var model_kick := 0.07
