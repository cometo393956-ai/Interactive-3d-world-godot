class_name HandGun
extends BoneAttachment3D
## The gun in the right hand of Alex's model, seen in third person.

## Where the gun sits in the palm, relative to the hand bone.
@export var grip := Transform3D.IDENTITY

var muzzle: Node3D

var _models: Dictionary[StringName, Node3D] = {}


func setup(gun: Gun) -> void:
	_show_gun(gun.config)
	gun.switched.connect(_show_gun)


## He needs both hands to climb.
func _process(_delta: float) -> void:
	visible = not (owner as Player).climber.is_moving()


## Each gun's model is built once and then only shown or hidden.
func _show_gun(config: GunConfig) -> void:
	if not _models.has(config.id):
		var model: Node3D = config.model.instantiate()
		add_child(model)
		model.transform = grip
		_models[config.id] = model
	for id in _models:
		_models[id].visible = id == config.id
	muzzle = _models[config.id].get_node("Muzzle")
