class_name DeadTrees
extends Node3D
## Gives each child the bark and the snow of one kind of dead tree.

@export var model: PackedScene
## The kind of each child, in order: a tree's name in the model.
@export var kinds: PackedStringArray = []


func _ready() -> void:
	var source := model.instantiate()
	for i in kinds.size():
		var tree: MeshInstance3D = get_child(i)
		tree.mesh = source.get_node(kinds[i]).mesh
	source.free()
