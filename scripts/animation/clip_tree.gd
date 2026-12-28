class_name ClipTree
extends RefCounted
## Small helpers to put an AnimationTree together from a model's clips.

var root := AnimationNodeBlendTree.new()

var _player: AnimationPlayer
var _skeleton: Skeleton3D


func _init(player: AnimationPlayer, skeleton: Skeleton3D) -> void:
	_player = player
	_skeleton = skeleton


## Starts the finished tree. The last node added is the pose that is shown.
func start(last: StringName) -> AnimationTree:
	root.connect_node(&"output", 0, last)
	var tree := AnimationTree.new()
	tree.tree_root = root
	_player.get_parent().add_child(tree)
	tree.anim_player = tree.get_path_to(_player)
	tree.active = true
	return tree


func add(name: StringName, node: AnimationNode, inputs: Array[StringName] = []) -> void:
	root.add_node(name, node)
	for i in inputs.size():
		root.connect_node(name, i, inputs[i])


func clip(name: StringName) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = name
	return node


## Strides that share one rhythm of a cycle a second, whatever their length.
## Follow it with a TimeScale to set the pace. keys: speed -> clip.
func strides(keys: Dictionary[float, StringName]) -> AnimationNodeBlendSpace1D:
	var space := AnimationNodeBlendSpace1D.new()
	space.min_space = 0.0
	space.max_space = keys.keys().max()
	space.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_CYCLIC_CONSTANT
	space.cyclic_length = 1.0
	for speed in keys:
		space.add_blend_point(clip(keys[speed]), speed, -1, keys[speed])
	return space


## The same in all directions: local x and z of the movement, up to 1.
func strides_around(idle: StringName, ahead: StringName, back: StringName, left: StringName, right: StringName) -> AnimationNodeBlendSpace2D:
	var space := AnimationNodeBlendSpace2D.new()
	space.sync_mode = AnimationNodeBlendSpace2D.SYNC_MODE_CYCLIC_CONSTANT
	space.cyclic_length = 1.0
	space.add_blend_point(clip(idle), Vector2.ZERO, -1, idle)
	space.add_blend_point(clip(ahead), Vector2(0, -1), -1, ahead)
	space.add_blend_point(clip(back), Vector2(0, 1), -1, back)
	space.add_blend_point(clip(left), Vector2(-1, 0), -1, left)
	space.add_blend_point(clip(right), Vector2(1, 0), -1, right)
	return space


## A clip that plays once over the pose below it, or is added on top of it.
func add_shot(name: StringName, clip_name: StringName, below: StringName, adds := false, fade_in := 0.05, fade_out := 0.15) -> AnimationNodeOneShot:
	var shot := AnimationNodeOneShot.new()
	shot.mix_mode = AnimationNodeOneShot.MIX_MODE_ADD if adds else AnimationNodeOneShot.MIX_MODE_BLEND
	shot.fadein_time = fade_in
	shot.fadeout_time = fade_out
	add(name + &"Clip", clip(clip_name))
	add(name, shot, [below, name + &"Clip"])
	return shot


## Lets a node move only this bone and everything that hangs on it.
func only_from(node: AnimationNode, bone: StringName) -> void:
	node.filter_enabled = true
	var base := _player.get_node(_player.root_node).get_path_to(_skeleton)
	var bones := PackedInt32Array([_skeleton.find_bone(bone)])
	while not bones.is_empty():
		var index := bones[-1]
		bones.remove_at(bones.size() - 1)
		node.set_filter_path(NodePath("%s:%s" % [base, _skeleton.get_bone_name(index)]), true)
		bones.append_array(_skeleton.get_bone_children(index))


## Cycles a second for a pace that keeps planted feet still on the ground.
## strides: speed -> metres covered by a full cycle at that speed.
static func pace(speed: float, strides_by_speed: Dictionary[float, float], idle_time: float) -> float:
	var stride := 0.0
	var before := 0.0
	for key in strides_by_speed:
		if stride > 0.0 and speed > before:
			stride = remap(minf(speed, key), before, key, stride, strides_by_speed[key])
		elif stride == 0.0:
			stride = strides_by_speed[key]
		if speed <= key:
			break
		before = key
	return maxf(speed / stride, 1.0 / idle_time)
