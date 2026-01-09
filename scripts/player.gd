class_name Player
extends CharacterBody2D

signal player_destroyed

const SCALE: float = 1.6
const MOVE_SPEED: int = 200

var min_x: int = 0
var max_x: int
var half_width: float
var player_bullet_scene: PackedScene = preload("res://Scenes/player_bullet.tscn")
var player_bullet: Node
var destroyed: bool

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_polygon_2d: CollisionPolygon2D = $Area2D/CollisionPolygon2D2
@onready var muzzle: Node2D = $Muzzle

func _ready() -> void:
	destroyed = false
	scale = Vector2(SCALE, SCALE)
	half_width = animated_sprite_2d.sprite_frames.get_frame_texture("default", 0).get_image().get_used_rect().size.x * 0.5 * SCALE
	spawn_bullet()


func _process(delta: float) -> void:
	if animated_sprite_2d.animation == "default" and animated_sprite_2d.frame == 0:
		if Input.is_action_just_pressed("shoot") and player_bullet:
			fire_bullet()

		var direction = Input.get_axis("move_left", "move_right")
		position.x += direction * MOVE_SPEED * delta
		if position.x < half_width:
			position.x = half_width
		if position.x > max_x - half_width:
			position.x = max_x - half_width


func _on_player_bullet_expired() -> void:
	spawn_bullet()


func set_environment_details(environment_width: int, spawn_position: Vector2) -> void:
	max_x = environment_width
	position = spawn_position


func spawn_bullet() -> void:
	if not destroyed:
		player_bullet = player_bullet_scene.instantiate()
		player_bullet.set_environment_details(get_viewport_rect().size.y, Globals.Bullets.PLAYER)
		add_child.call_deferred(player_bullet)
		player_bullet.position = muzzle.position
		player_bullet.connect("expired", _on_player_bullet_expired)


func fire_bullet() -> void:
	var bullet_pos = player_bullet.fire()
	remove_child(player_bullet)
	get_tree().get_root().add_child(player_bullet)
	player_bullet.global_position = bullet_pos
	player_bullet.scale = Vector2.ONE * SCALE
	player_bullet = null


func explode() -> void:
	if destroyed:
		return

	if not animated_sprite_2d.is_playing():
		animated_sprite_2d.pause()

	animated_sprite_2d.animation = "explode"
	animated_sprite_2d.frame = 0
	animated_sprite_2d.play("explode")
	collision_polygon_2d.set_deferred("disabled", true)
	if player_bullet:
		remove_child(player_bullet)
		player_bullet = null
	destroyed = true
	player_destroyed.emit()


func _on_animated_sprite_2d_animation_finished() -> void:
	if animated_sprite_2d.animation == "explode":
		animated_sprite_2d.animation = "default"
		animated_sprite_2d.frame = 1


func respawn_player() -> void:
	if animated_sprite_2d.is_playing():
		await get_tree().create_timer(1.0).timeout		# Allow explosion animation to finish

	if destroyed:
		position = Globals.PLAYER_SPAWN_POSITION

		animated_sprite_2d.animation = "default"
		animated_sprite_2d.frame = 0
		collision_polygon_2d.disabled = false
		destroyed = false
		spawn_bullet()


func _check_all_enemies_in_swarm() -> bool:
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		if enemy.phase != Globals.EnemyPhases.SWARM:
			return false
	
	return true


func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("PlayerArea") or body.is_in_group("Player"):
		return

	if body.has_method("explode"):
		body.explode()
	explode()
