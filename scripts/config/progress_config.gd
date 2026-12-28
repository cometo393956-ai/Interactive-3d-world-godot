class_name ProgressConfig
extends Resource
## Levels, coins and hunger. Edit data/config/progress.tres.

@export_group("Levels")
## XP to go from level 1 to 2, from 2 to 3, and so on.
@export var xp_for_next: Array[int] = [200, 325, 450, 575, 700, 825, 950, 1075, 1200]
@export var health_per_level := 50.0
## 0.05 is 5% more gun damage for each level after the first.
@export var damage_per_level := 0.05

@export_group("Start")
@export var start_coins := 50
@export var start_crystals := 48
## With an empty gun and an empty bag, a crystal grows back every so many
## seconds, up to this many. So he is never quite helpless.
@export var spare_crystals := 4
@export var spare_time := 2.0
@export var start_items: Dictionary[StringName, int] = {}

@export_group("Hunger")
## Real minutes in which a full bar empties.
@export var hunger_minutes := 30.0
## The bar flashes below this share.
@export_range(0.0, 1.0) var hungry_below := 0.2
## Share of his full health he loses per second with an empty bar.
@export var starve_per_second := 0.01
## Share of the bar a night's sleep uses.
@export var sleep_hunger := 0.06

@export_group("Armour")
## Share of the damage that armour takes away.
@export_range(0.0, 1.0) var armour_share := 0.2
