extends State

@export var alive_state: State

func enter () -> void:
	super()

func process_input(event: InputEvent) -> State:
	return null

func process_physics(delta: float) -> State:
	return null

func process_frame(delta: float) -> State:
	return null
