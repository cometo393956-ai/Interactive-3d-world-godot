extends BoneAttachment3D
## Miss Lucy's pen: it sits in her right hand while she writes, and lies on
## the desk when she does something else.

const GRIP := Vector3(0.0, 0.085, 0.03)
const ON_DESK := Vector3(-0.32, 0.812, -0.98)

var _pen: Node3D

@onready var _lucy: Actor = get_parent()


func _ready() -> void:
	var skeleton: Skeleton3D = _lucy.find_child("Skeleton3D")
	set_use_external_skeleton(true)
	set_external_skeleton(get_path_to(skeleton))
	bone_name = "hand_r"
	_pen = _lucy.get_parent().get_node("Room").find_child("pen")


func _process(_delta: float) -> void:
	if _lucy.clip == &"Write":
		# The tip stays on the paper, the feather leans back over her hand.
		var tip := global_transform * GRIP
		tip.y = 0.812
		var lean := Basis.from_euler(Vector3(-0.35, 0.0, 0.55))
		_pen.global_transform = Transform3D(lean, tip)
	else:
		_pen.global_transform = Transform3D(Basis.from_euler(Vector3(PI * 0.5, 0.6, 0.0)), ON_DESK)
