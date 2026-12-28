class_name KeyboardMouseInput
extends PlayerInput
## Fills PlayerInput from the keyboard and mouse.

const GUN_KEYS := 5

var _holds_click := false


func _ready() -> void:
	process_physics_priority = -10


func _physics_process(_delta: float) -> void:
	move = Input.get_vector("move_left", "move_right", "move_back", "move_forward")
	sprint = Input.is_action_pressed("sprint")
	crouch = Input.is_action_pressed("crouch")
	aim = Input.is_action_pressed("aim")
	# The second check keeps clicks that are shorter than one physics tick.
	fire = Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire")
	# The click that puts a trap down must not fire a shot as well.
	_holds_click = (_holds_click or places) and fire
	fire = fire and not places and not _holds_click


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
	elif event.is_action_pressed("eat"):
		queue_food()
	elif event.is_action_pressed("drink_potion"):
		queue_potion()
	elif event.is_action_pressed("place_trap"):
		queue_trap()
	elif event.is_action_pressed("fire") and places:
		queue_place()
	elif event.is_action_pressed("gun_before"):
		queue_gun(-1)
	elif event.is_action_pressed("gun_after"):
		queue_gun(-2)
	else:
		for i in GUN_KEYS:
			if event.is_action_pressed("gun_%d" % (i + 1)):
				queue_gun(i + 1)
