class_name PlantConfig
extends Resource
## One sort of plant: its models, size and solid trunk. One file per sort in
## data/plants/.

## Scene whose meshes are the shapes this plant can have.
@export var models: PackedScene
## Simple versions, in the same order, for those far away. May be empty.
@export var far_models: PackedScene
## Smallest and largest, compared with the model.
@export var sizes := Vector2(0.6, 1.4)
## Beyond this distance the simple version is drawn, or nothing without one.
@export var near_until := 65.0
## Extra metres that other trees leave free around it.
@export var room := 0.0

@export_group("At size 1")
## Radius of the solid trunk. 0 stops nobody.
@export var trunk_radius := 0.25
@export var trunk_height := 3.0
## Where the branches begin and end, and how far out they reach.
@export var crown_from := 1.0
@export var crown_to := 7.0
@export var crown_radius := 1.6
