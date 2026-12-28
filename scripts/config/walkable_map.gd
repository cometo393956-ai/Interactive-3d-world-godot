class_name WalkableMap
extends Resource
## Where monsters can walk, worked out beforehand by tools/bake_walkable.gd.

## Changes when the land, the plants or the villa's place change. A map with
## another key no longer fits the world.
@export var key := ""
## One per square of the land.
@export var meshes: Array[NavigationMesh] = []
