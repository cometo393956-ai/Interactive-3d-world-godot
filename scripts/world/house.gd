class_name House
extends Node3D
## The house: its health, its front door, who is safe inside, and where
## monsters stand to beat on it.

signal struck(damage: float, at: Vector3)
signal destroyed

# Metres of detour a monster accepts to have an attack spot to itself.
const SHARE_COST := 8.0
# Makes the door the first choice from any direction.
const DOOR_PULL := 100.0

@export var config: HouseConfig
@export var dust_scene: PackedScene
## Boxes in which Alex counts as inside: the rooms and the balcony.
@export var shelter: Array[AABB] = []
## Just outside the door. Monsters here notice who is inside once it is open.
@export var porch := AABB()

# Monster -> the attack spot it uses.
var _claims := {}

@onready var door: FrontDoor = $FrontDoor
@onready var bed: Interactable = $Bedside
@onready var health: Health = $Health
@onready var _spots: Array[Node] = $AttackSpots.get_children()
@onready var _door_spots: Array[Node] = [$AttackSpots/DoorLeft, $AttackSpots/DoorRight]
@onready var _inner_spot: Marker3D = $InnerDoorSpot


func _ready() -> void:
	health.setup(config.max_health)
	health.died.connect(func(_hit: Hit) -> void: _collapse())
	door.setup(config.door_health)
	add_to_group(Progress.SAVED)


func save_key() -> String:
	return "house"


func to_save() -> Dictionary:
	return {"health": health.current}


func from_save(data: Dictionary) -> void:
	health.current = data.health


func is_inside(point: Vector3) -> bool:
	var local := to_local(point)
	return shelter.any(func(box: AABB) -> bool: return box.has_point(local))


## In a room, not out on the balcony.
func is_under_roof(point: Vector3) -> bool:
	return shelter[0].has_point(to_local(point))


## A window or a piece of roof for something that flies: one of the closest.
## The Giant Bat goes for the balcony.
func bat_spot(from: Vector3, wants_balcony: bool) -> Marker3D:
	if wants_balcony:
		return $BatSpots/Balcony
	var spots := $BatSpots.get_children()
	spots.sort_custom(func(a: Marker3D, b: Marker3D) -> bool:
		return a.global_position.distance_squared_to(from) < b.global_position.distance_squared_to(from))
	return spots[randi() % 4]


## Someone inside cannot be reached from there: the door is shut and holds.
func shelters(point: Vector3, from: Vector3) -> bool:
	return is_inside(point) and not door.is_passable() and not is_inside(from)


## A monster here is in the house or at its open door, so it hears who is in.
func can_hear_inside(from: Vector3) -> bool:
	return is_inside(from) or (door.is_passable() and porch.has_point(to_local(from)))


## The best place to attack from: the door first, then the closest wall that
## is not crowded. An open door is only of use when the prey is inside.
## blocked: a spot it could not get to.
func claim_spot(monster: Node3D, prey_is_inside: bool, blocked: Marker3D = null) -> Marker3D:
	release_spot(monster)
	if is_inside(monster.global_position) and not door.is_passable():
		return _inner_spot # Shut in: break out.
	var best: Marker3D = null
	var best_cost := INF
	for spot: Marker3D in _spots:
		if spot == blocked:
			continue
		var cost := spot.global_position.distance_to(monster.global_position)
		var users := _claims.values().count(spot)
		if spot in _door_spots:
			if users > 0 or (door.is_passable() and not prey_is_inside):
				continue
			cost -= DOOR_PULL
		cost += users * SHARE_COST
		if cost < best_cost:
			best = spot
			best_cost = cost
	_claims[monster] = best
	return best


func release_spot(monster: Node3D) -> void:
	_claims.erase(monster)


## The door this spot belongs to has been opened or broken.
func is_spot_spent(spot: Marker3D) -> bool:
	return door.is_passable() and (spot in _door_spots or spot == _inner_spot)


## A blow from outside or inside. The door takes its own damage.
func strike(damage: float, at: Vector3, on_door := false) -> void:
	if on_door:
		door.strike(damage)
	else:
		health.lose(damage)
	struck.emit(damage, at)


func mend() -> void:
	health.heal(config.max_health * config.morning_repair)
	door.mend()


## Which part of the house a blow landed on, in words.
func place_name(at: Vector3) -> String:
	var local := to_local(at)
	if local.y > 6.2:
		return "roof"
	if local.y > 3.0 and local.z > 4.2 and absf(local.x) < 1.5:
		return "balcony"
	if absf(local.x) < 0.75 and local.z > 3.0:
		return "front door"
	if absf(local.x) > 4.7:
		return "kitchen wall" if local.x > 0.0 else "fireplace wall"
	return "front wall" if local.z > 0.0 else "back wall"


## Placeholder ruin: the lights go out in clouds of dust.
func _collapse() -> void:
	$Lights.hide()
	for spot: Marker3D in _spots:
		var dust: Impact = dust_scene.instantiate()
		add_child(dust)
		dust.burst(spot.global_position + Vector3.UP * randf_range(1.0, 3.0), spot.global_basis.z)
	destroyed.emit()
