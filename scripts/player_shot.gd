extends CharacterBody2D

var is_fired: bool

signal reset()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	is_fired = false

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if is_fired:
		position.y -= 750 * delta

func _on_player_fired(x_pos: Variant) -> void:
	position.x = x_pos
	is_fired = true

func _on_player_moved(x_pos: Variant) -> void:
	if not is_fired:
		position.x = x_pos

func _on_player_destroyed() -> void:
	queue_free()
