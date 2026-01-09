class_name PlayerBullet
extends Area2D

signal expired

var fired: bool = false
var direction: int = -1
var max_y: int

@export var bullet_type: Globals.Bullets
@export var bullet_speed: int = 1200


func _ready() -> void:
	if bullet_type == Globals.Bullets.ENEMY:
		direction = 1
		bullet_speed /= 3
	else:
		direction = -1


func _process(delta: float) -> void:
	if fired:
		position.y += bullet_speed * delta * direction
		
		if bullet_type == Globals.Bullets.PLAYER:
			if global_position.y < -5:
				fired = false
				expired.emit()
				queue_free()
		else:
			if global_position.y > max_y:
				fired = false
				queue_free()


func fire() -> Vector2:
	var current_global_pos = global_position
	fired = true
	return current_global_pos


func set_environment_details(environment_height: int, type: Globals.Bullets) -> void:
	max_y = environment_height + 5
	bullet_type = type


func _on_body_entered(body: Node2D) -> void:
	if fired:
		if bullet_type == Globals.Bullets.PLAYER and body.is_in_group("Enemy"):
			if body.has_method("explode"):
				body.explode()
				expired.emit()
				queue_free()
		elif bullet_type == Globals.Bullets.ENEMY and body.is_in_group("Player"):
			if body.has_method("explode"):
				body.explode()
				#expired.emit()
				queue_free()
