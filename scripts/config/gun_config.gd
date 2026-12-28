class_name GunConfig
extends Resource
## Everything that makes one gun different from another. One file per gun in
## data/guns/.

@export var id: StringName
@export var display_name := "Gun"
## One short line for the shop.
@export var note := ""
@export var icon: Texture2D
## Coins Elira asks for it. 0 means she does not sell it.
@export var price := 0
## Placeholder or real model. It points along -Z and has a "Muzzle" marker.
@export var model: PackedScene

@export_group("Damage")
@export var damage := 22.0
@export var headshot_multiplier := 2.0
## For shots at a monster that has not noticed Alex.
@export var stealth_multiplier := 1.5
## Share of the headshots that are critical, and how much more they do.
@export_range(0.0, 1.0) var critical_chance := 0.2
@export var critical_multiplier := 2.0
@export var max_range := 220.0
## Fire damage after a hit. A new hit restarts the burn; burns do not add up.
@export var burn_damage_per_second := 6.0
@export var burn_duration := 3.0

## Each pellet of a shot does the full damage and flies within this many
## degrees of its middle.
@export var pellets := 1
@export var pellet_spread := 0.0
## Speed of whoever it hit, compared with normal, and for how many seconds.
@export_range(0.0, 1.0) var slow_scale := 1.0
@export var slow_seconds := 0.0

@export_group("Special")
## Damage to ghouls, vampires and ghosts, compared with others.
@export var undead_multiplier := 1.0
## Its lightning jumps to so many others, within this distance, each time
## with this share of the damage.
@export var chain_targets := 0
@export var chain_range := 7.0
@export_range(0.0, 1.0) var chain_share := 0.6
## It explodes: everybody within this distance is hurt, less at the edge.
@export var blast_radius := 0.0
@export var blast_damage := 0.0
## Share of the blast that hurts Alex himself.
@export_range(0.0, 1.0) var blast_own_share := 0.35
@export var blast_push := 7.0
@export var has_scope := false

@export_group("Upgrades")
## 0.2 is 20% more damage, and more shots in the magazine, per upgrade.
@export var damage_per_upgrade := 0.2
@export var magazine_per_upgrade := 0.25

@export_group("Firing")
## Crystals from the bag that load one shot.
@export var crystals_per_shot := 1
## For fast guns: shots that one crystal loads.
@export var shots_per_crystal := 1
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
## Colour of its light, tracers and sparks.
@export var color := Color(1, 0.55, 0.2)
## Metres the gun model jumps back per shot.
@export var model_kick := 0.07
