extends Node2D

const ENEMY_MIN_X = 36
const ENEMY_MAX_X = 750 - ENEMY_MIN_X
const ENEMY_X_DELTA = 48
const ENEMY_Y_DELTA = 35
const RED_ENEMY_Y = 199
const PURPLE_ENEMY_Y = RED_ENEMY_Y + ENEMY_Y_DELTA
const BLUE_ENEMY_MIN_Y = PURPLE_ENEMY_Y + ENEMY_Y_DELTA

var RedEnemy = preload("res://scenes/galaxian_red.tscn")
var PurpleEnemy = preload("res://scenes/galaxian_purple.tscn")
var BlueEnemy = preload("res://scenes/galaxian_blue.tscn")
var TimedEnemyShot = preload("res://scenes/enemy_shot.tscn")
var Player = preload("res://scenes/player.tscn")
var PlayerShot = preload("res://scenes/player_shot.tscn")
var enemy_direction = 1	# this will determine whether the enemy swarm is moving left(-1) or right(1)
var leftmost_enemy_x: int = 750		# used to check how far left the enemies can be moved
var rightmost_enemy_x: int = 0		# used to check how far right the enemies can be moved
@onready var yellow_enemy_left: CharacterBody2D = $YellowEnemyLeft
@onready var yellow_enemy_right: CharacterBody2D = $YellowEnemyRight

func _ready() -> void:
	# Spawns the enemies so that neighbours are on a different animation frame
	for x in 10:
		if 2 <= x and x <= 7:	# only 6 reds
			spawn_enemy(RedEnemy, ENEMY_MIN_X + ENEMY_X_DELTA * x, RED_ENEMY_Y, x % 4)
		if 1 <= x and x <= 8:	# only 8 purples
			spawn_enemy(PurpleEnemy, ENEMY_MIN_X + ENEMY_X_DELTA * x, PURPLE_ENEMY_Y, x % 4)
		spawn_enemy(BlueEnemy, ENEMY_MIN_X + ENEMY_X_DELTA * x, BLUE_ENEMY_MIN_Y, x % 4)
		spawn_enemy(BlueEnemy, ENEMY_MIN_X + ENEMY_X_DELTA * x, BLUE_ENEMY_MIN_Y + ENEMY_Y_DELTA, x % 4)
		spawn_enemy(BlueEnemy, ENEMY_MIN_X + ENEMY_X_DELTA * x, BLUE_ENEMY_MIN_Y + 2 * ENEMY_Y_DELTA, x % 4)
	spawn_enemy_shot(Vector2(600, 400))

func spawn_enemy(enemy_type: Object, x: int, y: int, frame: int) -> void:
	var enemy = enemy_type.instantiate()
	add_child(enemy)
	enemy.get_child(1).frame = frame
	enemy.scale = Vector2(1.6, 1.6)
	enemy.position = Vector2(x, y)
	check_enemy_position(enemy.position)

	# Add to groups based on type
	if enemy_type == RedEnemy:
		enemy.add_to_group("red_enemies")
	elif enemy_type == PurpleEnemy:
		enemy.add_to_group("purple_enemies")
	elif enemy_type == BlueEnemy:
		enemy.add_to_group("blue_enemies")

func _process(_delta: float) -> void:
	check_enemy_formation_bounds()
	if leftmost_enemy_x <= ENEMY_MIN_X:
		enemy_direction = 1
	elif rightmost_enemy_x >= ENEMY_MAX_X:
		enemy_direction = -1
	for group in ["red_enemies", "purple_enemies", "blue_enemies"]:
		for enemy in get_tree().get_nodes_in_group(group):
			enemy.position.x += enemy_direction * 0.25
	yellow_enemy_left.position.x += enemy_direction * 0.25
	yellow_enemy_right.position.x += enemy_direction * 0.25

func check_enemy_formation_bounds() -> void:
	leftmost_enemy_x = 750
	rightmost_enemy_x = 0
	for group in ["red_enemies", "purple_enemies", "blue_enemies"]:
		for enemy in get_tree().get_nodes_in_group(group):
			check_enemy_position(enemy.position)

func check_enemy_position(location: Vector2) -> void:
	if location.x < leftmost_enemy_x:
		leftmost_enemy_x = int(location.x)
	if location.x > rightmost_enemy_x:
		rightmost_enemy_x = int(location.x)


func _on_timer_timeout() -> void:
	spawn_enemy_shot(Vector2(600, 400))

func spawn_entity(entity: Object, location: Vector2) -> void:
	var entity_instance = entity.instantiate()
	entity_instance.scale = Vector2(1.6, 1.6)
	entity_instance.position = location
	get_tree().current_scene.add_child(entity_instance)

func spawn_enemy_shot(location: Vector2) -> void:
	spawn_entity(TimedEnemyShot, location)

#func spawn_player_shot(location: Vector2) -> void:
	#spawn_entity(PlayerShot, location)

func _on_player_respawn() -> void:
	spawn_entity(Player, Vector2(375.0, 925.0))
	spawn_entity(PlayerShot, Vector2(375.0, 892.0))
