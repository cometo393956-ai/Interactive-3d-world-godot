class_name Pumpkin
extends Node3D
## A pumpkin to shoot at. A shot goes through and leaves a hole on each
## side; enough of them break it into pieces.

signal holed
signal broken

const MAX_HOLES := 4
const HURTBOX_MASK := 4
const WORLD_MASK := 1
# Wider than any pumpkin, to look for the way out from behind.
const THROUGH := 1.5
const PIECE_DENSITY := 60.0
# The solid body sits a little inside the skin, so shots meet the skin first.
const BODY_SCALE := 0.92
const DRAW_DISTANCE := 90.0
const LIFT := 0.06
const MIN_RISE := 0.8

@export var config: PumpkinConfig
## Has a Skin, an Inside, a Stem and the Chunks it breaks into.
@export var model: PackedScene
@export var size := 1.0
@export var skin_look: ShaderMaterial
@export var inside_look: ShaderMaterial

var shots := 0
var is_broken := false

var _holes: PackedVector4Array = []

@onready var _health: Health = $Health
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _body: StaticBody3D = $Body
@onready var _bits: PumpkinBits = $Bits
@onready var _sound: AudioStreamPlayer3D = $Sound
@onready var _parts: Node3D = model.instantiate()
@onready var _skin: MeshInstance3D = _parts.get_node("Skin")
@onready var _inside: MeshInstance3D = _parts.get_node("Inside")
@onready var _stem: MeshInstance3D = _parts.get_node("Stem")


func _ready() -> void:
	_health.setup(INF) # Shots are counted instead.
	_health.damaged.connect(_on_hit)
	_parts.scale = Vector3.ONE * size
	for part: MeshInstance3D in _parts.get_children():
		part.visible = part in [_skin, _inside, _stem]
		part.visibility_range_end = DRAW_DISTANCE
	_inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_parts)
	var hull := _skin.mesh.create_convex_shape(true, true)
	_add_hull(_hurtbox, hull, size)
	_add_hull(_body, hull, size * BODY_SCALE)


func _add_hull(to: CollisionObject3D, hull: Shape3D, hull_scale: float) -> void:
	var points: PackedVector3Array = hull.points
	for i in points.size():
		points[i] *= hull_scale
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var collision := CollisionShape3D.new()
	collision.shape = shape
	to.add_child(collision)


func _on_hit(hit: Hit) -> void:
	if is_broken:
		return
	shots += 1
	_sound.play()
	if shots >= config.shots_to_break:
		_break(hit)
		return
	var way_out := _way_out(hit)
	_cut(hit.position, config.hole_radius)
	_cut(way_out, config.exit_radius)
	_bits.throw(hit.position, -hit.direction, config.shot_bits / 3, 0.6)
	_bits.throw(way_out, hit.direction, config.shot_bits, 1.0)
	holed.emit()


## Where the shot leaves the pumpkin again.
func _way_out(hit: Hit) -> Vector3:
	var beyond := hit.position + hit.direction * THROUGH
	var query := PhysicsRayQueryParameters3D.create(beyond, hit.position, HURTBOX_MASK)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	return result.position if result.get("collider") == _hurtbox else hit.position


func _cut(at: Vector3, radius: float) -> void:
	if _holes.size() >= MAX_HOLES:
		return
	if _holes.is_empty(): # From now on it does not look like the others.
		_skin.set_surface_override_material(0, skin_look.duplicate())
		_inside.set_surface_override_material(0, inside_look.duplicate())
	var place := _parts.to_local(at)
	_holes.append(Vector4(place.x, place.y, place.z, radius / size))
	var padded := _holes.duplicate()
	padded.resize(MAX_HOLES)
	for part: MeshInstance3D in [_skin, _inside]:
		var look: ShaderMaterial = part.get_surface_override_material(0)
		look.set_shader_parameter("holes", padded)
		look.set_shader_parameter("hole_count", _holes.size())


func _break(hit: Hit) -> void:
	is_broken = true
	_hurtbox.queue_free()
	_body.queue_free()
	_skin.hide()
	_inside.hide()
	var middle := _parts.to_global(_skin.get_aabb().get_center())
	var pieces: Array[RigidBody3D] = []
	for part: MeshInstance3D in _parts.get_children():
		if part.name.begins_with("Chunk") or part == _stem:
			pieces.append(_throw_piece(part, middle, hit))
	_bits.throw(middle, Vector3.UP, config.break_bits, 1.0)
	broken.emit()
	await get_tree().create_timer(config.settle_time, false).timeout
	for piece in pieces:
		piece.freeze = true
		piece.get_child(0).queue_free()


func _throw_piece(part: MeshInstance3D, middle: Vector3, hit: Hit) -> RigidBody3D:
	var piece := RigidBody3D.new()
	piece.collision_layer = 0
	piece.collision_mask = WORLD_MASK
	# The snow is only a skin, so nothing may start in it or fly into it fast.
	piece.continuous_cd = true
	piece.position = _parts.position + Vector3.UP * LIFT
	_add_hull(piece, part.mesh.create_convex_shape(true, true), size)
	add_child(piece)
	part.show()
	part.reparent(piece, false)
	part.scale = Vector3.ONE * size
	var box := part.get_aabb()
	piece.mass = maxf(box.get_volume() * PIECE_DENSITY * pow(size, 3.0), 0.1)
	var away := (part.to_global(box.get_center()) - middle).normalized()
	piece.linear_velocity = (away + Vector3.UP * randf_range(0.3, 0.9)) * config.piece_speed * randf_range(0.6, 1.2) \
			+ hit.direction * config.shot_push * randf_range(0.5, 1.2)
	piece.linear_velocity.y = maxf(piece.linear_velocity.y, MIN_RISE)
	piece.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	return piece
