class_name PlayBot
extends PlayerInput
## Plays like a person would, only through PlayerInput: it turns with limited
## speed, its hand trembles, and it walks, dodges, drinks and changes guns.
## Used by play_test.gd.

## Degrees of tremble, share of shots meant for the head, seconds before it
## reacts, share of blows it dodges, and metres at which it begins to shoot.
const SKILLS: Dictionary[String, Dictionary] = {
	"poor": {"tremble": 1.4, "heads": 0.15, "reaction": 0.6, "dodges": 0.2, "hand": 7.0, "range": 28.0},
	"normal": {"tremble": 0.85, "heads": 0.35, "reaction": 0.4, "dodges": 0.5, "hand": 10.0, "range": 38.0},
	"good": {"tremble": 0.45, "heads": 0.7, "reaction": 0.25, "dodges": 0.8, "hand": 14.0, "range": 55.0},
}
const WORLD_MASK := 1
# Farther away than this it takes single, careful shots.
const CAREFUL := 15.0
const CAREFUL_PAUSE := 0.45
const TOO_CLOSE := 5.5
const THINK := 0.15

var skill: Dictionary = SKILLS.normal
var player: Player
var world: Node3D
var pack: VillaMonsters
var dens: Dens
var house: House
## Where it stands when nobody is near. INF: where it is.
var post := Vector3.INF
## It walks there and does nothing else than shoot.
var goal := Vector3.INF
var may_fight := true
## Counted for the report.
var potions := 0
var dodges := 0

var _target: Node3D
var _box: Hurtbox
var _seen_for := 0.0
var _think_left := 0.0
var _error := Vector2.ZERO
var _error_goal := Vector2.ZERO
var _error_left := 0.0
var _way := PackedVector3Array()
var _way_left := 0.0
var _side := 1.0
var _side_left := 0.0
var _drink_left := 0.0
var _judged: Dictionary[int, bool] = {}
var _still := 0.0
var _calm_left := 0.0
var _aside := Vector3.ZERO
var _aside_left := 0.0


## Nothing to shoot at for this long.
var idle_time := 0.0


func _physics_process(delta: float) -> void:
	move = Vector2.ZERO
	sprint = false
	fire = false
	aim = false
	if player.is_dead() or get_tree().paused:
		return
	_drink_left -= delta
	_look_after_itself()
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = THINK
		_choose()
	idle_time = 0.0 if _target != null else idle_time + delta
	if _target != null and may_fight:
		_fight(delta)
	elif goal != Vector3.INF:
		_walk(goal, delta)
	elif post != Vector3.INF and player.global_position.distance_to(post) > 2.0:
		_walk(post, delta)


func enemies() -> Array[Node3D]:
	var all: Array[Node3D] = []
	if dens.den != null:
		all.assign(dens.den.guards)
		var hall := dens.den as VillaHall
		if hall != null and hall.portal != null and not hall.portal.health.is_dead():
			all.append(hall.portal)
	else:
		for monster in pack.living():
			if monster.marches or monster.is_hunting():
				all.append(monster)
	return all


func _look_after_itself() -> void:
	var share := player.health.current / player.health.max_health
	if share < 0.4 and _drink_left <= 0.0 and player.bag.count(&"potion") > 0:
		queue_potion()
		potions += 1
		_drink_left = 1.5
	elif (player.hunger.fullness < 0.6 or share < 0.6) and _drink_left <= 0.0:
		queue_food()
		_drink_left = 3.0


func _choose() -> void:
	var best: Node3D = null
	var best_score := INF
	var eye := player.eye_position()
	for enemy in enemies():
		var health: Health = enemy.get("health")
		if health.is_dead():
			continue
		var gap := eye.distance_to(enemy.global_position)
		var box := _box_of(enemy)
		if gap > skill.range or box == null or not _sees(_middle_of(box)):
			continue
		var score := gap * (0.7 if enemy == _target else 1.0) * (2.0 if enemy is MonsterPortal else 1.0)
		if score < best_score:
			best = enemy
			best_score = score
	if best != _target:
		_seen_for = 0.0
	_target = best
	if best == null:
		return
	if _box == null or not is_instance_valid(_box) or not best.is_ancestor_of(_box) or randf() < 0.06:
		_box = _box_of(best)
	_choose_gun(best_score)


func _middle_of(box: Hurtbox) -> Vector3:
	return (box.get_child(0) as Node3D).global_position if box.get_child_count() > 0 else box.global_position


func _sees(at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(player.eye_position(), at, WORLD_MASK)
	return player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## A weak point that shows, else the head or the body.
func _box_of(enemy: Node3D) -> Hurtbox:
	var body: Hurtbox = null
	var head: Hurtbox = null
	for box: Hurtbox in enemy.find_children("*", "Hurtbox"):
		if box.collision_layer == 0 or not box.monitorable:
			continue
		if box.multiplier > 1.0 and box.is_visible_in_tree():
			return box
		if box.is_head:
			head = box
		else:
			body = box
	if head != null and (body == null or randf() < skill.heads):
		return head
	return body


func _choose_gun(gap: float) -> void:
	var wanted := &"ember_rifle"
	var boss: bool = _target.get("config") is MonsterConfig and (_target.config as MonsterConfig).is_boss
	var is_bat := _target is Bat
	if player.bag.crystals < 25:
		wanted = &"storm_repeater"
	elif boss or gap > 28.0 and not is_bat:
		wanted = &"light_longrifle"
	elif gap < 9.0 and not is_bat:
		wanted = &"frost_shotgun"
	elif is_bat or gap < 25.0:
		wanted = &"storm_repeater"
	var owned := player.bag.owned_guns()
	for i in owned.size():
		if owned[i].id == wanted and player.gun.config != owned[i] and not player.gun.is_reloading():
			queue_gun(i + 1)


func _fight(delta: float) -> void:
	_seen_for += delta
	if not is_instance_valid(_box) or not is_instance_valid(_target):
		_target = null
		return
	var at := _middle_of(_box)
	var gap := player.eye_position().distance_to(at)
	aim = gap > 4.0
	_turn(at, gap, delta)
	_keep_away(gap, delta)


func _turn(at: Vector3, gap: float, delta: float) -> void:
	_error_left -= delta
	if _error_left <= 0.0:
		_error_left = randf_range(0.15, 0.35)
		_error_goal = Vector2(randfn(0.0, skill.tremble), randfn(0.0, skill.tremble))
	_error = _error.lerp(_error_goal, 1.0 - exp(-8.0 * delta))
	var way := (at - player.eye_position()).normalized()
	var wanted := Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(asin(way.y))) + _error
	var rig: CameraRig = player.get_node("CameraRig")
	var off := Vector2(wrapf(wanted.x - rad_to_deg(rig.yaw), -180.0, 180.0), wanted.y - rad_to_deg(rig.pitch))
	if _seen_for > skill.reaction:
		var step := (off * (1.0 - exp(-float(skill.hand) * delta))).limit_length(420.0 * delta)
		_turn_by(step, rig)
	var enough := 0.45 + rad_to_deg(atan(0.22 / maxf(gap, 0.5)))
	_calm_left -= delta
	fire = _seen_for > skill.reaction and off.length() < enough and gap < player.gun.config.max_range and _calm_left <= 0.0
	if fire and gap > CAREFUL and player.gun.config.id != &"storm_repeater":
		_calm_left = CAREFUL_PAUSE


func _turn_by(degrees: Vector2, rig: CameraRig) -> void:
	var config := player.config
	var aim_speed := config.aim_sensitivity_scale * (config.tree_sensitivity if player.is_perched() else 1.0)
	aim_speed *= minf(player.gun.config.aim_field_of_view / CameraRig.PLAIN_SIGHTS, 1.0)
	add_look(Vector2(-degrees.x, -degrees.y) / (config.mouse_sensitivity * Settings.mouse * lerpf(1.0, aim_speed, rig.aim_blend)))


## Walks backwards and sideways from whoever comes close, and dodges blows.
func _keep_away(_gap: float, delta: float) -> void:
	_side_left -= delta
	if _side_left <= 0.0:
		_side_left = randf_range(1.0, 2.5)
		_side = [-1.0, 1.0].pick_random()
	var away := Vector3.ZERO
	for enemy in enemies():
		var from := player.global_position - enemy.global_position
		var is_big: bool = enemy.get("config") is MonsterConfig and enemy.config.is_boss
		if from.length() < TOO_CLOSE * (1.6 if is_big else 1.0) and not enemy is Bat and not enemy is MonsterPortal:
			away += Vector3(from.x, 0.0, from.z).normalized() / maxf(from.length(), 0.5)
			_maybe_dodge(enemy, from.length())
	if away == Vector3.ZERO or _is_up():
		return
	var side := away.cross(Vector3.UP).normalized() * _side
	_steer((away.normalized() + side * 0.7).normalized())
	aim = false
	sprint = away.length() > 0.35


func _maybe_dodge(enemy: Node3D, gap: float) -> void:
	var is_striking: bool = enemy.get("state") == (Monster.State.ATTACK if enemy is Monster else DenMonster.State.ATTACK)
	var id := enemy.get_instance_id()
	if not is_striking:
		_judged.erase(id)
	elif not _judged.has(id) and gap < 4.0:
		_judged[id] = true
		if randf() < skill.dodges:
			dodges += 1
			queue_dodge()


## On the balcony or in a tree it stays where it is.
func _is_up() -> bool:
	return dens.den == null and house.is_under_roof(player.global_position) or player.is_perched() or player.global_position.y - house.global_position.y > 2.5 and dens.den == null


func _walk(to: Vector3, delta: float) -> void:
	_way_left -= delta
	if _way_left <= 0.0:
		_way_left = 1.0
		if dens.den != null:
			_way = dens.den.path(player.global_position, to)
			if dens.den.is_clear(player.global_position, to):
				_way = PackedVector3Array([to])
		else:
			_way = NavigationServer3D.map_get_path(player.get_world_3d().navigation_map, player.global_position, to, true)
	while not _way.is_empty() and _flat(_way[0] - player.global_position).length() < 0.6:
		_way.remove_at(0)
	var next := _way[0] if not _way.is_empty() else to
	var way := _flat(next - player.global_position)
	if way.length() < 0.15:
		return
	var rig: CameraRig = player.get_node("CameraRig")
	var off := Vector2(wrapf(rad_to_deg(atan2(-way.x, -way.z) - rig.yaw), -180.0, 180.0), -rad_to_deg(rig.pitch))
	_turn_by((off * (1.0 - exp(-8.0 * delta))).limit_length(420.0 * delta), rig)
	_steer(way.normalized())
	sprint = way.length() > 1.5
	_still = _still + delta if player.velocity.length() < 0.5 else 0.0
	if _still > 1.2:
		# Caught on something: a step aside, as anybody would.
		_still = 0.0
		_aside_left = randf_range(0.4, 1.0)
		_aside = way.normalized().rotated(Vector3.UP, [-1.0, 1.0].pick_random() * randf_range(1.2, 2.4))
	if _aside_left > 0.0:
		_aside_left -= delta
		_steer(_aside)


func _steer(way: Vector3) -> void:
	var local := way.rotated(Vector3.UP, -player.view_yaw())
	move = Vector2(local.x, -local.z).limit_length(1.0)


func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
