class_name KeyboardMouseInput
extends PlayerInput
## Fills PlayerInput from the keyboard and mouse.


func _ready() -> void:
	process_physics_priority = -10


func _physics_process(_delta: float) -> void:
	move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	sprint = Input.is_action_pressed("sprint")
	crouch = Input.is_action_pressed("crouch")
	aim = Input.is_action_pressed("aim")
	# The second check keeps clicks that are shorter than one physics tick.
	fire = Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_look(event.screen_relative)
	elif event.is_action_pressed("jump"):
		queue_jump()
	elif event.is_action_pressed("reload"):
		queue_reload()
	elif event.is_action_pressed("dodge"):
		queue_dodge()
	elif event.is_action_pressed("interact"):
		queue_interact()
