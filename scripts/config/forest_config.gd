class_name ForestConfig
extends Resource
## Where plants grow and how they move. Edit data/config/forest.tres.

@export_group("Groups")
## Spots tried for trees. Those between the groups stay empty.
@export var tree_tries := 5200
## Metres from one group to the next, roughly.
@export var group_distance := 46.0
## 0 fills the land with trees, 1 leaves almost none.
@export var openness := 0.5
## The same, far from the house.
@export var far_openness := 0.56
## Trees stand at least this far apart, times their size.
@export var tree_gap := 2.5
## Share of the trees that are firs where the other kind rules.
@export var mixed_share := 0.16
## At most this many little firs round a tree at the edge of a group.
@export var young_trees := 3
@export var shrub_clumps := 420
@export var shrubs_per_clump := Vector2i(2, 7)

@export_group("Kept open")
## Trails through the woods, as lists of x and z. They bend a little.
@export var trails: Array[PackedVector2Array] = []
@export var trail_width := 6.0
## No trees or shrubs closer to the house than this.
@export var clear_radius := 20.0
@export var shrub_clear_radius := 14.0
## No trees in this strip (x, z, width, depth) in front of the balcony.
@export var open_view := Rect2(-12, 0, 22, 72)
## Nothing grows around these spots: x, z and how far.
@export var clearings: Array[Vector3] = []
## The way from the house to the villa has no trees, so Alex sees attackers
## come and they do not have to split up.
@export var lane_width := 26.0
## From the balcony he sees the villa between its corners, this far from its middle.
@export var villa_half_width := 30.0

@export_group("Special trees")
## Rare trees with glowing leaves (x, z).
@export var glow_trees := PackedVector2Array()
@export var glow_light := 1.6
## How many twisted trees stand around the villa's walls.
@export var twisted_trees := 12
## Shortest and longest wait between two creaks close to Alex, in seconds.
@export var creak_pause := Vector2(4.0, 11.0)
@export var creak_range := 32.0

@export_group("Climbable trees")
## Where the giants stand (x, z), and the spot Alex looks at from the
## branch (x, z). No trees grow just in front of him on that side.
@export var giants := PackedVector4Array()
## Alex sits here: metres along the branch, and its height.
@export var seat := Vector2(2.2, 6.63)
## He can start to climb this far from the bark.
@export var climb_reach := 1.9
## Blows on the trunk until he falls.
@export var hits_to_fall := 60.0
## Blows forgotten per second once they stop.
@export var grip_recovery := 4.0
## Degrees the view jumps when a blow lands. Keep it small: he has to aim.
@export var hit_jolt := 0.25

@export_group("Movement")
## Wind with the least and the heaviest snowfall, 0 to 1.
@export var wind := Vector2(0.25, 1.0)
## How hard shrubs shake when somebody pushes through.
@export var brush_shake := 0.5
@export var shot_shake := 0.6
## Radius of a shrub of size 1.
@export var shrub_radius := 0.65

@export_group("Snow from branches")
## Shortest and longest wait between two falls of snow near Alex, in seconds.
@export var snow_pause := Vector2(2.5, 8.0)
@export var snow_range := 40.0
## Puffs and clumps that fall by themselves, and after a shot.
@export var fall_bits := Vector2i(26, 14)
@export var shot_bits := Vector2i(46, 34)
