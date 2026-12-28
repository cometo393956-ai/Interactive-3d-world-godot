class_name HintsConfig
extends Resource
## Short notes shown the first time something new appears.

## Name of the moment -> its title and its text.
@export var notes: Dictionary[StringName, PackedStringArray] = {}
## Seconds a note stays, and how much longer for each letter.
@export var stay := 4.0
@export var per_letter := 0.045
## Quiet between two notes.
@export var pause := 1.2
## Metres at which something counts as seen.
@export var monster_near := 30.0
@export var den_monster_near := 17.0
@export var animal_near := 45.0
@export var place_near := 13.0
@export var tree_near := 8.0
## Large places are noticed from farther away.
@export var wide_places: Dictionary[StringName, float] = {&"villa": 35.0, &"lake": 62.0, &"swamp": 32.0}
## Below this share of his health the potion is mentioned.
@export_range(0.0, 1.0) var hurt_below := 0.5
@export var few_crystals := 12
