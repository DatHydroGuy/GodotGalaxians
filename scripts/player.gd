class_name Player
extends Area2D

const SPEED: float = 240.0
const FPS: float = 60.0
var x_vel: float
var x_pos: int
var min_x: int
var max_x: int
var movement_scale: float
var has_fired: bool
var is_destroyed: bool
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var state_machine: Node = $StateMachine

signal moved(x_pos)
signal fired(x_pos)
signal destroyed()
signal respawn()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	state_machine.init(self)
	#movement_scale = SPEED / FPS
	#x_pos = int(get_viewport_rect().size[0] / 2.0)
	#var default_texture = animated_sprite_2d.sprite_frames.get_frame_texture("default", 0)
	#min_x = int((int(default_texture.get_width() / (2.0 * movement_scale)) + 1) * movement_scale)
	#max_x = int(get_viewport_rect().size[0] - min_x)
	#has_fired = false
	#is_destroyed = false

# 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	state_machine.process_physics(delta)
	#if is_destroyed:
		#return
#
	#if Input.is_action_just_pressed("shoot") and not has_fired:
		#x_pos = int(position.x)
		#emit_signal("fired", x_pos)
		#has_fired = true
#
	#var direction = Input.get_axis("left", "right")
	#if direction:
		#if position.x > min_x and position.x < max_x:
			#x_vel = direction * SPEED
		#elif position.x == min_x and direction > 0:
			#x_vel = direction * SPEED
		#elif position.x == max_x and direction < 0:
			#x_vel = direction * SPEED
		#else:
			#x_vel = 0.0
	#else:
		#x_vel = 0.0
	#position.x = clamp(position.x + x_vel * delta, min_x, max_x)
	#
	#emit_signal("moved", position.x + direction * delta)

func _on_player_shot_reset() -> void:
	has_fired = false

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_shot"):
		is_destroyed = true
		emit_signal("destroyed")
		area.queue_free()
		animated_sprite_2d.play("explode")

func _on_animated_sprite_2d_animation_finished() -> void:
	queue_free()
	emit_signal("respawn")
	has_fired = false
