class_name Climber
extends Node
## Alex in a tree: takes him up the trunk to his branch, keeps him there,
## and brings him down again, one way or the other.

enum Pose { GROUND, UP, SITTING, DOWN }

# Shares of the climb spent getting to the trunk and going up it. The rest
# takes him from the trunk to the branch.
const AT_TRUNK := 0.12
const AT_BRANCH := 0.72
# He goes up beside his branch, not through it.
const CLIMB_SIDE := deg_to_rad(65.0)
# From the middle of his body to the bark while he climbs.
const HUG := 0.4
# How far below the seat he lets go of the trunk.
const REACH_UP := 0.3
# From the hips to where his feet would be if he stood. He sits this much lower.
const SEAT_DEPTH := 0.83

var pose := Pose.GROUND
## The tree he is in or on. Null while he stands on the ground.
var tree: ClimbTree
## Shaken off and still in the air: he cannot steer.
var is_falling := false

var _progress := 0.0
var _start := Vector3.ZERO

@onready var _player: Player = owner


func is_moving() -> bool:
	return pose == Pose.UP or pose == Pose.DOWN


func climb(into: ClimbTree) -> void:
	if pose != Pose.GROUND or _player.is_dead():
		return
	tree = into
	_start = _player.global_position
	_begin(Pose.UP)


func climb_down() -> void:
	if pose != Pose.SITTING:
		return
	_start = tree.foot_spot(_player.config.climb_gap)
	_begin(Pose.DOWN)


## Shaken off, or dead: he drops from where he is.
func fall(push: Vector3) -> void:
	if pose == Pose.GROUND:
		return
	_player.velocity = push
	is_falling = true
	_let_go()


## Moves him along the climb. Called by the player every tick in a tree.
func update(delta: float) -> void:
	if not is_moving():
		return
	_progress = minf(_progress + delta / _player.config.climb_time, 1.0)
	_player.global_position = _way(_progress if pose == Pose.UP else 1.0 - _progress)
	if _progress < 1.0:
		return
	if pose == Pose.UP:
		pose = Pose.SITTING
		tree.is_taken = true
	else:
		_let_go()


## He has let go of the trunk, or not reached it yet on the way down.
func is_on_branch() -> bool:
	return pose == Pose.SITTING or (is_moving() and _share() > AT_BRANCH)


## Where he faces: the trunk while he climbs, then away from it or across
## the branch, whichever is closest to where he looks.
func facing(look_yaw: float) -> float:
	var along := tree.branch_yaw()
	if is_moving() and not is_on_branch():
		return along - CLIMB_SIDE + PI
	var best := along
	for way: float in [along + PI * 0.5, along - PI * 0.5]:
		if absf(angle_difference(way, look_yaw)) < absf(angle_difference(best, look_yaw)):
			best = way
	return best


## True once, when he hits the ground after being shaken off.
func take_landing() -> bool:
	var landed := is_falling and _player.is_on_floor()
	if landed:
		is_falling = false
	return landed


## 0 on the ground, 1 on the branch.
func _share() -> float:
	return _progress if pose == Pose.UP else 1.0 - _progress


func _begin(next: Pose) -> void:
	pose = next
	_progress = 0.0
	tree.is_taken = false
	_player.set_solid(false)


func _let_go() -> void:
	pose = Pose.GROUND
	tree.is_taken = false
	tree = null
	_player.set_solid(true)


func _way(share: float) -> Vector3:
	var seat := tree.seat.global_position
	var side := Vector3.FORWARD.rotated(Vector3.UP, tree.branch_yaw() - CLIMB_SIDE)
	var low := tree.global_position + side * (tree.trunk_radius + HUG)
	var top := Vector3(low.x, seat.y - REACH_UP, low.z) - side * 0.22
	low.y = maxf(low.y, tree.ground_height(low))
	if share < AT_TRUNK:
		return _start.lerp(low, smoothstep(0.0, 1.0, share / AT_TRUNK))
	if share < AT_BRANCH:
		return low.lerp(top, inverse_lerp(AT_TRUNK, AT_BRANCH, share))
	return top.lerp(seat, smoothstep(0.0, 1.0, inverse_lerp(AT_BRANCH, 1.0, share)))
