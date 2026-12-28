class_name DenConfig
extends Resource
## A place under the ground, or the inside of the villa: its shape, who
## guards it and what can be found there. One file per place in data/dens/.

@export var id: StringName
@export var title := "Cave"
@export var entry_text := "Enter the cave"

@export_group("Way in")
## Where its mouth stands on the map, and which way it looks, in degrees.
@export var mouth := Vector2.ZERO
@export var mouth_turn := 0.0

@export_group("Shape of a cave")
## x, z, radius and height of each room. The first is the one Alex enters.
@export var rooms := PackedVector4Array()
## Pairs of rooms that a tunnel joins.
@export var tunnels := PackedVector2Array()
@export var tunnel_width := 3.2
@export var tunnel_height := 3.0
## The way out of the first room, in degrees.
@export var exit_turn := 180.0
@export var noise_seed := 1

@export_group("Shape of rooms in a house")
## A map with one letter for each square metre: # is wall, a dot is floor,
## + is a doorway. Digits are guards. Other letters stand for props.
@export var plan := PackedStringArray()
@export var legend: Dictionary[String, DenProp] = {}
@export var room_height := 4.4

@export_group("Look")
@export var wall: Material
@export var floor_look: Material
@export var roof_look: Material
@export var wainscot: Material
@export var props: Array[DenProp] = []
## Light that comes from nowhere, so that nothing is fully black.
@export var ambient := Color(0.3, 0.35, 0.5)
@export var ambient_energy := 1.0
@export var haze := Color(0.02, 0.025, 0.04)
@export var haze_density := 0.02

@export_group("Who lives there")
@export var guards: Array[MonsterConfig] = []
## The room of each of them.
@export var guard_rooms := PackedInt32Array()

@export_group("What is found there")
@export var chest_rooms := PackedInt32Array()
@export var chest_coins := Vector2i(30, 60)
@export var gem_rooms := PackedInt32Array()
@export var gem_scene: PackedScene
@export var chest_scene: PackedScene
## Number of the lost page here, from 0. -1 means none.
@export var page := -1
@export var page_room := 0
@export var page_scene: PackedScene
## A gun on a stone, guarded by the boss.
@export var prize: GunConfig
@export var prize_room := 0
@export var prize_scene: PackedScene
