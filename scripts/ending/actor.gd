class_name Actor
extends Node3D
## Somebody in a scene who plays clips and walks from place to place.

const WALK_SPEED := 1.25
const RUN_SPEED := 3.6
const TURN_SPEED := 7.0
const FADE := 0.3

## Clip played when the wanted one is missing.
@export var spare := &"Idle"
## Clips from another model with the same skeleton.
@export var more_clips: AnimationLibrary

## The clip he plays now.
var clip := &""

@onready var _clips: AnimationPlayer = find_child("AnimationPlayer")


func _ready() -> void:
	if more_clips != null:
		_clips.add_animation_library(&"more", more_clips)
	play(spare)


func play(wanted: StringName) -> void:
	clip = wanted
	for name: StringName in [wanted, "more/" + wanted, wanted + "-loop", spare]:
		if _clips.has_animation(name):
			_clips.play(name, FADE)
			return


## Walks there in a straight line and turns the way he goes.
func walk_to(place: Vector3, runs := false) -> void:
	play(&"Run" if runs else &"Stroll" if more_clips != null else &"Walk")
	var speed := RUN_SPEED if runs else WALK_SPEED
	while global_position.distance_to(place) > 0.02:
		await get_tree().process_frame
		var delta := get_process_delta_time()
		var way := place - global_position
		rotation.y = rotate_toward(rotation.y, atan2(way.x, way.z), TURN_SPEED * delta)
		global_position = global_position.move_toward(place, speed * delta)
	play(spare)
