class_name DenProp
extends Resource
## Something that stands or hangs in a cave or in the villa, and how often.

enum Place { WALL, FLOOR, ROOF, TUNNEL }

@export var scene: PackedScene
@export var place := Place.WALL
## Fewest and most in one room. In tunnels: metres between two of them (x).
@export var count := Vector2i(1, 2)
@export var scale := Vector2(0.9, 1.2)
## Metres above the floor.
@export var height := 0.0
## Metres out from the wall.
@export var gap := 0.8
## It blocks the way with this radius. 0 lets everybody walk through.
@export var solid := 0.0
## Only in these rooms. Empty means in all but the first.
@export var rooms := PackedInt32Array()
