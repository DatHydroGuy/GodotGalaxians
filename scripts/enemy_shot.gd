extends Area2D

const SPEED: int = 500
var velocity := Vector2.ZERO

func _ready() -> void:
	velocity = Vector2(0, SPEED)
	add_to_group("enemy_shot")

func _physics_process(delta: float) -> void:
	position += velocity * delta
