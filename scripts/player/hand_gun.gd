class_name HandGun
extends BoneAttachment3D
## The gun in the right hand of Alex's model, seen in third person.

## Where the gun sits in the palm, relative to the hand bone.
@export var grip := Transform3D.IDENTITY

var muzzle: Node3D


func setup(gun: Gun) -> void:
	var model: Node3D = gun.config.model.instantiate()
	add_child(model)
	model.transform = grip
	muzzle = model.get_node("Muzzle")


## He needs both hands to climb.
func _process(_delta: float) -> void:
	visible = not (owner as Player).climber.is_moving()
