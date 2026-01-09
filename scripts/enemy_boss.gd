class_name BossEnemy
extends CharacterBody2D

const SCALE: float = 1.6
const MOVE_SPEED: int = 200
const ROTATION_SPEED = 2.0 * PI
const ROTATION_MIN = 2.0
const PIVOT_DISTANCE: int = 50
const MAX_BULLETS: int = 3
const TURN_BACK_HEIGHT: float = 0.6

@export var enemy_type: Globals.Enemies
@export var phase: Globals.EnemyPhases = Globals.EnemyPhases.SWARM
@export var starting_frame: int = 0

var pivot_point: Vector2
var rotation_direction: int
var flip_angle: float = 0.0
var dive_target: Vector2
var swarm_position: Vector2
var swarm_offset: int
var reversed_flip: bool
var rotation_max = 2 * PI - ROTATION_MIN
var bullets_fired: int = 0
var enemy_bullet_scene: PackedScene = preload("res://Scenes/enemy_bullet.tscn")
var enemy_bullet: Node
var curve: Curve2D = Curve2D.new()
var path: Path2D = Path2D.new()
var path_sample_point: float = 0.0
var melee: bool = false
var melee_movement_noise: FastNoiseLite = FastNoiseLite.new()
var melee_movement_timer: float = 0.0
var num_escorts_at_charge_start: int
var points_scored: int

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var score_sprite: Sprite2D = $ScoreSprite
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var muzzle: Node2D = $Muzzle
@onready var shoot_timer: Timer = $ShootTimer
@onready var score_timer: Timer = $ScoreTimer


func _ready() -> void:
	scale = Vector2(SCALE, SCALE)
	num_escorts_at_charge_start = 0
	points_scored = 60	# default score for destroying boss in the swarm
	shoot_timer.stop()
	shoot_timer.set_wait_time(1.25 + randf() * 0.5)
	melee_movement_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	melee_movement_noise.seed = randi()
	melee_movement_noise.frequency = 0.1
	melee_movement_noise.fractal_octaves = 3


func _process(delta: float) -> void:
	if animated_sprite_2d.animation != "explode":
		_bounds_check(delta)
	
		if phase == Globals.EnemyPhases.SWARM:
			_setup_flip()
		elif phase == Globals.EnemyPhases.FLIP:
			_pivot_around_point(delta)
		elif phase == Globals.EnemyPhases.DIVE1:
			_perform_initial_dive(delta)
		elif phase == Globals.EnemyPhases.DIVE2:
			_perform_final_dive(delta)
		elif phase == Globals.EnemyPhases.RESET:
			_reset_into_swarm(delta)
		elif phase == Globals.EnemyPhases.MELEE:
			_melee_to_swarm_position(delta)


func _bounds_check(delta: float) -> void:
	if position.x < 0 or position.x > Globals.VIEWPORT_WIDTH:
		if num_escorts_at_charge_start == 0:
			Globals.escaped_boss.emit()
			queue_free()
			
		position.y = -25
		position.x = swarm_position.x + swarm_offset
		if melee:
			_melee_to_swarm_position(delta)
		else:
			phase = Globals.EnemyPhases.RESET
			_reset_into_swarm(delta)


func _melee_to_swarm_position(delta: float) -> void:
	num_escorts_at_charge_start = _count_escorts()
	if position.y < swarm_position.y:
		position.y += 1
		melee_movement_timer += delta * 5.0  # How "fast" time moves in the noise space
		position.x += melee_movement_noise.get_noise_1d(melee_movement_timer) * 3.0
	elif position.y >= swarm_position.y and position.y < swarm_position.y + 5:
		bullets_fired = 0
		shoot_timer.stop()
		shoot_timer.set_wait_time(1.0)
		shoot_timer.start()
		_prepare_dive_path()
	elif position.y >= Globals.VIEWPORT_HEIGHT + 25:
		position.y = -25


func _reset_into_swarm(delta: float) -> void:
	position.x = swarm_position.x + swarm_offset
	position.y += 1
	if position.y >= swarm_position.y - 2 * PIVOT_DISTANCE and position.y < swarm_position.y:
		
		# un-rotate from diving orientation back to swarm orientation
		if absf(flip_angle) < PI:
			flip_angle += delta * ROTATION_SPEED
			rotation = PI + flip_angle * -rotation_direction
		else:
			flip_angle = 0
			rotation = 0
	
	elif position.y >= swarm_position.y:
		position.y = swarm_position.y
		flip_angle = 0
		rotation = 0
		
		# re-start the idle (default) animation and synchronise it with others in the same swarm column
		if not animated_sprite_2d.is_playing():
			animated_sprite_2d.pause()
		
		animated_sprite_2d.animation = "default"
		var new_frame = (starting_frame + Globals.master_frame) % 4
		animated_sprite_2d.set_frame_and_progress(new_frame, Globals.master_frame_progress)
		animated_sprite_2d.play("default")
		bullets_fired = 0
		shoot_timer.stop()
		shoot_timer.set_wait_time(1.25 + randf() * 0.5)
		phase = Globals.EnemyPhases.SWARM


func _perform_final_dive(delta: float) -> void:
	path_sample_point += delta * 0.4
	global_position = curve.sample(1, path_sample_point)
	var player_position = get_tree().get_first_node_in_group("Player").global_position

	if position.y < player_position.y:
		var vec_diff = player_position - global_position
		rotation = clamp(vec_diff.angle() + PI * 0.5, ROTATION_MIN, rotation_max)
	elif position.y >= Globals.VIEWPORT_HEIGHT + 25:
		if num_escorts_at_charge_start == 0:
			Globals.escaped_boss.emit()
			queue_free()

		position.y = -25
		position.x = swarm_position.x
		flip_angle = 0
		rotation = PI
		if melee:
			phase = Globals.EnemyPhases.MELEE
		else:
			phase = Globals.EnemyPhases.RESET


func _perform_initial_dive(delta: float) -> void:
	path_sample_point += delta * 0.4
	global_position = curve.sample(0, path_sample_point)
	var player_position = get_tree().get_first_node_in_group("Player").global_position
	var vec_diff = player_position - global_position
	rotation = lerp_angle(rotation, vec_diff.angle() + PI * 0.5, delta * 2.5)
	
	if position.y >= Globals.VIEWPORT_HEIGHT * TURN_BACK_HEIGHT:
		dive_target = global_position + 1.5 * vec_diff
		path_sample_point = 0.0
		
		# Update curve point with up-to-date player position
		curve.remove_point(2)
		player_position = get_tree().get_first_node_in_group("Player").global_position
		var extrapolated_player_position = player_position - global_position
		
		# Ensure the enemy ship goes far enough off the bottom of the screen to perform a reset
		while global_position.y + extrapolated_player_position.y < Globals.VIEWPORT_HEIGHT + 50:
			extrapolated_player_position *= 1.1
		
		curve.add_point(global_position + extrapolated_player_position)
		phase = Globals.EnemyPhases.DIVE2


func _count_escorts() -> int:
	var escorts = 0
	var my_id = get_instance_id()

	for red in get_tree().get_nodes_in_group("RedEnemies"):
		if red.boss_id == my_id:
			escorts += 1
	
	return escorts


func _pivot_around_point(delta: float) -> void:
	var offset = Vector2.from_angle(flip_angle) * PIVOT_DISTANCE
	num_escorts_at_charge_start = _count_escorts()

	if absf(flip_angle) < PI:
		position.x = pivot_point.x + offset.x * rotation_direction
		position.y = pivot_point.y - offset.y
		flip_angle += delta * ROTATION_SPEED
		rotation = flip_angle * -rotation_direction
	else:
		# Flip manouevre complete, set up dive path
		flip_angle = PI
		rotation = flip_angle * -rotation_direction

		_prepare_dive_path()


func _prepare_dive_path() -> void:
	if animated_sprite_2d.animation != "explode":
		animated_sprite_2d.pause()
		animated_sprite_2d.frame = 1

	var turn_back_screen_fraction: float
	if melee:
		turn_back_screen_fraction = 0.2 if position.x > Globals.VIEWPORT_WIDTH * 0.5 else 0.8
	else:
		# Determine which side of the screen to move towards based on position during the initial flip
		if rotation_direction == 1:
			turn_back_screen_fraction = 0.2 if reversed_flip else 0.8
		else:
			turn_back_screen_fraction = 0.8 if reversed_flip else 0.2
	
	dive_target = Vector2(Globals.VIEWPORT_WIDTH * turn_back_screen_fraction, Globals.VIEWPORT_HEIGHT * TURN_BACK_HEIGHT)

	# Define curve based on current position, mid-point, and player position
	curve = Curve2D.new()
	curve.add_point(global_position, Vector2.UP * 100, Vector2.DOWN * 200)
	curve.add_point(dive_target, Vector2.UP * 100, Vector2.DOWN * 100)
	curve.add_point(get_tree().get_first_node_in_group("Player").global_position)
	path.set_curve(curve)
	path_sample_point = 0.0
	phase = Globals.EnemyPhases.DIVE1


func _fire_bullet() -> void:
	# instantiate bullet
	enemy_bullet = enemy_bullet_scene.instantiate()
	enemy_bullet.set_environment_details(get_viewport_rect().size.y, Globals.Bullets.ENEMY)
	enemy_bullet.position = muzzle.global_position
	enemy_bullet.rotation = 0
	enemy_bullet.scale = Vector2.ONE * SCALE

	# fire bullet
	var bullet_pos = enemy_bullet.fire()
	get_tree().get_root().add_child(enemy_bullet)
	enemy_bullet.global_position = bullet_pos
	enemy_bullet = null

	# check if we can fire again and reset timer if required
	bullets_fired += 1
	shoot_timer.stop()
	if bullets_fired < MAX_BULLETS:
		shoot_timer.set_wait_time(randf_range(0.5, 0.7))
		shoot_timer.start()


func _setup_flip() -> void:
	if position.x < Globals.VIEWPORT_WIDTH * 0.5:
		if position.x > 100:
			_set_rotation_direction(1, false)		# flip to the left, head to the right of the screen
		else:
			_set_rotation_direction(-1, true)		# flip to the right, head to the right of the screen
	else:
		if position.x < Globals.VIEWPORT_WIDTH - 100:
			_set_rotation_direction(-1, false)		# flip to the right, head to the left of the screen
		else:
			_set_rotation_direction(1, true)		# flip to the left, head to the left of the screen


func _set_rotation_direction(direction: int, reverse_flip: bool) -> void:
	# direction should be 1 or -1
	if direction != 1 and direction != -1:
		# bad value, so pick a random one
		direction = 1 if randf() > 0.5 else -1
	
	pivot_point = position - Vector2(PIVOT_DISTANCE * direction, 0)
	
	# Set global values which are used later to determine how to flip the ship and the path it takes
	rotation_direction = direction
	reversed_flip = reverse_flip


func _on_animated_sprite_2d_animation_finished() -> void:
	if points_scored == 60:
		Globals.score_points.emit(60)
		queue_free()
	else:
		animated_sprite_2d.visible = false
		rotation = 0

		if points_scored == 200:
			Globals.score_points.emit(200)
			score_sprite.texture.region = Rect2(32.0, 0.0, 32.0, 32.0)
		elif points_scored == 300:
			Globals.score_points.emit(300)
			score_sprite.texture.region = Rect2(64.0, 0.0, 32.0, 32.0)
		elif points_scored == 800:
			Globals.score_points.emit(800)
			score_sprite.texture.region = Rect2(96.0, 0.0, 32.0, 32.0)
		else:
			Globals.score_points.emit(150)

		score_sprite.visible = true

	score_timer.start()


func _on_shoot_timer_timeout() -> void:
	_fire_bullet()


func explode() -> void:
	shoot_timer.stop()
	if phase == Globals.EnemyPhases.SWARM:
		points_scored = 60
	else:
		var curr_escorts = _count_escorts()
		if curr_escorts == 2:
			points_scored = 300
		elif curr_escorts == 1:
			points_scored = 200
		elif curr_escorts == 0:
			if num_escorts_at_charge_start == 2:
				points_scored = 800
			elif num_escorts_at_charge_start == 1:
				points_scored = 200
			else:
				points_scored = 150
	
	phase = Globals.EnemyPhases.DEAD
	if not animated_sprite_2d.is_playing():
		animated_sprite_2d.pause()
	animated_sprite_2d.animation = "explode"
	animated_sprite_2d.frame = 0
	animated_sprite_2d.play("explode")
	collision_shape_2d.set_deferred("disabled", true)


func attack() -> void:
	shoot_timer.start()
	phase = Globals.EnemyPhases.FLIP


func apply_swarm_offset(offset: int) -> void:
	swarm_offset = offset


func set_environment_details(spawn_position: Vector2) -> void:
	swarm_position = spawn_position
	position = spawn_position


func _on_score_timer_timeout() -> void:
	queue_free()
