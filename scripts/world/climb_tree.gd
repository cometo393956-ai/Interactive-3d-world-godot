class_name ClimbTree
extends Node3D
## A giant tree Alex can climb. Up there monsters cannot reach him, so they
## gather round the trunk and beat on it until he loses his hold.

## A monster hit the trunk. grip: 1 a firm hold, 0 he falls.
signal struck(grip: float)

# Places round the trunk: a ring that strikes, and one that waits behind it.
const FIRST_RING := 8
const SECOND_RING := 12
const RING_GAP := 1.7
# From the bark to a monster that strikes it.
const STRIKE_GAP := 0.85
# Blows are forgotten after this many quiet seconds.
const QUIET_TIME := 6.0
const SNOW_BITS := Vector2i(10, 6)
const FULL_SHAKE := 0.3

## True while Alex sits on the branch.
var is_taken := false
var trunk_radius := 1.0

var _config: ForestConfig
var _forest: Forest
var _plant: Plant
var _player: Player
var _hits := 0.0
var _quiet := 0.0
# Monster -> its place, counted from the first ring outwards.
var _claims: Dictionary[Node3D, int] = {}

@onready var seat: Interactable = $Seat
@onready var _foot: Interactable = $Foot
@onready var _thud: AudioStreamPlayer3D = $Thud
@onready var _groan: AudioStreamPlayer3D = $Groan


## plant: the tree the forest drew here. Its branch points along local x.
func setup(forest: Forest, plant: Plant, player: Player, turn: float) -> void:
	_forest = forest
	_config = forest.config
	_plant = plant
	_player = player
	position = plant.position
	rotation.y = turn
	trunk_radius = plant.sort.trunk_radius * plant.size


func _ready() -> void:
	_foot.radius = trunk_radius + _config.climb_reach
	_foot.prompt = "Climb"
	_foot.used.connect(func() -> void: _player.climber.climb(self))
	seat.position = Vector3(_config.seat.x, _config.seat.y - Climber.SEAT_DEPTH, 0.0)
	seat.used.connect(_player.climber.climb_down)


func _process(delta: float) -> void:
	# The text would be in the way of a careful shot.
	seat.prompt = "" if _player.is_aiming or not is_taken else "Climb down"
	_quiet += delta
	if _quiet > QUIET_TIME:
		_hits = maxf(_hits - _config.grip_recovery * delta, 0.0)


## 1 a firm hold, 0 he falls.
func grip() -> float:
	return 1.0 - _hits / _config.hits_to_fall


## The way the branch points, as a yaw.
func branch_yaw() -> float:
	return rotation.y - PI * 0.5


func ground_height(at: Vector3) -> float:
	return _forest.ground.height_at(at.x, at.z)


## Where Alex steps down, below his branch and clear of the trunk.
func foot_spot(gap: float) -> Vector3:
	var at := global_position + Vector3.FORWARD.rotated(Vector3.UP, branch_yaw() - Climber.CLIMB_SIDE) * (trunk_radius + gap)
	at.y = ground_height(at) + 0.05
	return at


## A place round the trunk for this monster, the closest one of the first
## ring that is free, or one behind it.
func claim_spot(monster: Node3D) -> int:
	release_spot(monster)
	var best := FIRST_RING + SECOND_RING - 1
	var best_cost := INF
	for i in FIRST_RING + SECOND_RING:
		if i == FIRST_RING and best_cost < INF:
			break
		if i in _claims.values():
			continue
		var cost := spot_position(i).distance_squared_to(monster.global_position)
		if cost < best_cost:
			best = i
			best_cost = cost
	_claims[monster] = best
	return best


func release_spot(monster: Node3D) -> void:
	_claims.erase(monster)


## From here a monster reaches the trunk.
func is_front(spot: int) -> bool:
	return spot < FIRST_RING


## Monsters beat on it, so others near by know where Alex is.
func is_besieged() -> bool:
	return _hits > 0.0 and _quiet < QUIET_TIME


func has_free_front() -> bool:
	return _claims.values().filter(is_front).size() < FIRST_RING


func spot_position(spot: int) -> Vector3:
	var in_front := is_front(spot)
	var angle := TAU * spot / FIRST_RING if in_front else TAU * (spot - FIRST_RING + 0.5) / SECOND_RING
	var out := trunk_radius + STRIKE_GAP + (0.0 if in_front else RING_GAP)
	var at := global_position + Vector3.RIGHT.rotated(Vector3.UP, angle) * out
	at.y = ground_height(at)
	return at


## A monster hit the trunk.
func strike(from: Vector3) -> void:
	if _player.climber.tree != self:
		return
	_quiet = 0.0
	_hits += 1.0
	var way := (global_position - from) * Vector3(1, 0, 1)
	_forest.shake_tree(_plant, way, lerpf(FULL_SHAKE, 0.08, grip()), SNOW_BITS)
	_thud.play()
	if not _groan.playing and grip() < 0.6:
		_groan.play()
	struck.emit(grip())
	if _hits >= _config.hits_to_fall:
		_hits = 0.0
		_player.shake_off(self)
