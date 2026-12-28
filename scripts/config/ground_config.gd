class_name GroundConfig
extends Resource
## Shape of the snowy test ground. Edit data/config/test_ground.tres.

@export var world_seed := 7
## Side length in metres (1 m grid).
@export var size := 240
@export var hill_height := 9.0
@export var hill_frequency := 0.012
## The ground is flat out to this radius, then blends into the hills.
@export var flat_radius := 14.0
@export var blend_radius := 40.0
## The villa stands here (x, z) on a second flat area.
@export var villa_position := Vector2(-62, 78)
@export var villa_flat_radius := 33.0
@export var villa_blend_radius := 48.0
@export var tree_count := 170
## At most this many little firs round each tree. They have no collision.
@export var young_trees := 3
@export var rock_count := 45
## Clumps of more trees, with this many in each, from smallest to tallest.
@export var grove_count := 84
@export var grove_trees := Vector2i(5, 13)
@export var grove_sizes := Vector2(0.3, 1.9)
## No two trees stand closer than this.
@export var tree_gap := 2.4
@export var bush_count := 1200
@export var bush_clear_radius := 14.0
## Trees in patches farther away than this are drawn in a simple version.
@export var far_trees_from := 65.0
## Bushes farther away than this are not drawn.
@export var bushes_until := 95.0
## No trees or rocks closer to the house than this.
@export var clear_radius := 20.0
## No trees or rocks in this strip either (x, z, width, depth): the view from
## the balcony. The groves may come closer, up to open_view.
@export var clear_strip := Rect2(-16, 0, 32, 85)
@export var open_view := Rect2(-12, 0, 22, 72)
## The groves also leave this much room between the house and the villa, so
## Alex sees attackers come and they do not have to split up.
@export var lane_width := 26.0
