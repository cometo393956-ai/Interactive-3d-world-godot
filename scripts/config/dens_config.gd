class_name DensConfig
extends Resource
## Rules for all caves and the villa's rooms. Edit data/config/dens.tres.

@export var places: Array[DenConfig] = []
@export var mouth_scene: PackedScene
@export var fade_time := 0.35
## Guards are back every morning. Gems grow back after this many days.
@export var gem_days := 2
@export var gems_per_vein := Vector2i(2, 3)
@export var mine_time := 1.4
## Shots of the Rune Launcher that lie beside it.
@export var prize_crystals := 60

@export_group("Monster portal")
@export var portal_health := 1500.0
## How much smaller the next night is once the portal is broken.
@export_range(0.0, 1.0) var portal_share := 0.3

@export_group("Lost pages")
@export var page_titles: Array[String] = []
@export var page_texts: Array[String] = []
