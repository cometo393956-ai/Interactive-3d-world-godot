class_name GroundConfig
extends Resource
## Shape of the snowy land. Edit data/config/test_ground.tres.
## After a change, run tools/bake_walkable.gd (see PROGRESS.md).

@export var world_seed := 7
## Side length in metres, a multiple of 50.
@export var size := 1000
## Metres between two points of the ground.
@export var cell := 2.0
@export var hill_height := 9.0
@export var hill_frequency := 0.012
## Far from the house the hills grow to this times their height.
@export var far_hills := 1.5
@export var far_from := 230.0
@export var far_until := 400.0
## The ground is flat out to this radius, then blends into the hills.
@export var flat_radius := 14.0
@export var blend_radius := 40.0
## The villa stands here (x, z) on a second flat area.
@export var villa_position := Vector2(-187, 235)
@export var villa_flat_radius := 33.0
@export var villa_blend_radius := 48.0
@export var rock_count := 45
## No rocks closer to the house than this.
@export var clear_radius := 20.0
## No rocks in this strip either (x, z, width, depth): the view from the balcony.
@export var clear_strip := Rect2(-16, 0, 32, 85)

@export_group("Places")
## More flat places: x, z, radius, and the radius where the hills begin.
@export var flats := PackedVector4Array()
## How far each of them lies below the hills around it.
@export var flat_depths := PackedFloat32Array()
