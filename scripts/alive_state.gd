extends State

@export var explode_state: State

func enter () -> void:
	super()
	parent.movement_scale = parent.SPEED / parent.FPS
	parent.x_pos = int(parent.get_viewport_rect().size[0] / 2.0)
	var default_texture = parent.animated_sprite_2d.sprite_frames.get_frame_texture("default", 0)
	parent.min_x = int((int(default_texture.get_width() / (2.0 * parent.movement_scale)) + 1) * parent.movement_scale)
	parent.max_x = int(parent.get_viewport_rect().size[0] - parent.min_x)
	parent.has_fired = false
	parent.is_destroyed = false

func process_input(event: InputEvent) -> State:
	return null

func process_physics(delta: float) -> State:
	if parent.is_destroyed:
		return

	if Input.is_action_just_pressed("shoot") and not parent.has_fired:
		parent.x_pos = int(parent.position.x)
		parent.emit_signal("fired", parent.x_pos)
		parent.has_fired = true

	var direction = Input.get_axis("left", "right")
	if direction:
		if parent.position.x > parent.min_x and parent.position.x < parent.max_x:
			parent.x_vel = direction * parent.SPEED
		elif parent.position.x == parent.min_x and direction > 0:
			parent.x_vel = direction * parent.SPEED
		elif parent.position.x == parent.max_x and direction < 0:
			parent.x_vel = direction * parent.SPEED
		else:
			parent.x_vel = 0.0
	else:
		parent.x_vel = 0.0
	parent.position.x = clamp(parent.position.x + parent.x_vel * delta, parent.min_x, parent.max_x)
	
	parent.emit_signal("moved", parent.position.x + direction * delta)
	return null


func process_frame(delta: float) -> State:
	return null
