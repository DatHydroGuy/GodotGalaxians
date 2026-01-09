extends Node

signal all_enemies_in_swarm

const ENEMY_MIN_X: int = 36
const ENEMY_X_DELTA: int = 48
const ENEMY_Y_DELTA: int = 35
const RED_ENEMY_Y: int = 199
const PURPLE_ENEMY_Y: int = RED_ENEMY_Y + ENEMY_Y_DELTA
const BLUE_ENEMY_MIN_Y: int = PURPLE_ENEMY_Y + ENEMY_Y_DELTA
const MELEE_LIMIT: int = 7

@export var swarm_speed: float = 0.25

var blue_enemy_scene: PackedScene = preload("res://Scenes/enemy_blue.tscn")
var purple_enemy_scene: PackedScene = preload("res://Scenes/enemy_purple.tscn")
var red_enemy_scene: PackedScene = preload("res://Scenes/enemy_red.tscn")
var boss_enemy_scene: PackedScene = preload("res://Scenes/enemy_boss.tscn")
var swarm_direction: int = 1		# this will determine whether the enemy swarm is moving left(-1) or right(1)
var rightmost_enemy_x: int = 0		# used to check how far right the enemies can be moved
var leftmost_enemy_x: int			# used to check how far left the enemies can be moved
var viewport_width: int
var enemy_max_x: int
var swarm_ships: Array = []
var swarm_offset: float = 0
var enemies_remaining: int
var extra_bosses: int = 0

@onready var swarm_timer: Timer = $Timer


func _ready() -> void:
	_reset_level()


func _process(_delta: float) -> void:
	if len(get_tree().get_nodes_in_group("Enemy")) == 0:
		Globals.next_level.emit()
		queue_free()
	
	check_enemy_formation_bounds()
	if leftmost_enemy_x <= ENEMY_MIN_X:
		swarm_direction = 1
	elif rightmost_enemy_x >= enemy_max_x:
		swarm_direction = -1

	swarm_offset += swarm_direction * swarm_speed
	
	enemies_remaining = 0
	var all_enemies_in_swarm_phase = true

	for group in ["RedEnemies", "PurpleEnemies", "BlueEnemies", "BossEnemies"]:
		var enemy_group = get_tree().get_nodes_in_group(group)

		for enemy in enemy_group:
			enemies_remaining += 1

			if enemy.phase == Globals.EnemyPhases.SWARM:
				enemy.position.x += swarm_direction * swarm_speed
			else:
				all_enemies_in_swarm_phase = false

			if enemy.phase == Globals.EnemyPhases.RESET:
				enemy.apply_swarm_offset(swarm_offset)
	
	if all_enemies_in_swarm_phase:
		all_enemies_in_swarm.emit()


func check_enemy_formation_bounds() -> void:
	leftmost_enemy_x = viewport_width
	rightmost_enemy_x = 0
	for group in ["RedEnemies", "PurpleEnemies", "BlueEnemies", "BossEnemies"]:
		for enemy in get_tree().get_nodes_in_group(group):
			check_enemy_swarm_position(enemy.swarm_position)


func check_enemy_swarm_position(swarm_location: Vector2) -> void:
	swarm_location.x += swarm_offset
	if swarm_location.x < leftmost_enemy_x:
		leftmost_enemy_x = int(swarm_location.x)
	if swarm_location.x > rightmost_enemy_x:
		rightmost_enemy_x = int(swarm_location.x)


func setup(view_width: float, additional_bosses: int) -> void:
	viewport_width = int(view_width)
	leftmost_enemy_x = viewport_width
	enemy_max_x = viewport_width - ENEMY_MIN_X
	extra_bosses = additional_bosses


func create_convoy(boss_position: Vector2, rotate_dir: int, reverse_flip: bool, boss_id: int) -> void:
	var convoy_escorts = []
	for escort_ship in get_tree().get_nodes_in_group("RedEnemies"):
		if escort_ship.phase != Globals.EnemyPhases.SWARM:
			continue

		escort_ship.escort_offset = escort_ship.global_position - boss_position
		var escort_distance = escort_ship.escort_offset.length()
		if escort_distance <= Globals.CLOSEST_ESCORT_RADIUS:
			if len(convoy_escorts) == 0:
				convoy_escorts.append(escort_ship)
			else:
				convoy_escorts.insert(0, escort_ship)
		elif escort_distance > Globals.CLOSEST_ESCORT_RADIUS and escort_distance <= Globals.FURTHEST_ESCORT_RADIUS:
			convoy_escorts.append(escort_ship)
	
	# if more than 2 escorts, keep the closest (at index 0) and randomly drop one of the others
	if len(convoy_escorts) > 2:
		var index_to_drop = [1, 2].pick_random()
		convoy_escorts[index_to_drop].escort_offset = Vector2.ZERO
		convoy_escorts.pop_at(index_to_drop)
	
	for escort in convoy_escorts:
		escort.boss_id = boss_id
		escort.set_convoy_rotation_direction.call_deferred(rotate_dir, reverse_flip)
		escort.attack()


func reset_into_swarm() -> void:
	swarm_timer.stop()
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		# bosses with no escorts can still escape, so no need to "un-melee" them
		if enemy.get("num_escorts_at_charge_start") == 0:
			continue

		enemy.melee = false


func _spawn_enemies() -> void:
	# Spawns the enemies so that neighbours are on a different animation frame
	for x in 10:
		if x == 3 or x == 6:
			_spawn_enemy(boss_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * x, RED_ENEMY_Y - ENEMY_Y_DELTA - 5))
		if 2 <= x and x <= 7:	# only 6 reds
			_spawn_enemy(red_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * x, RED_ENEMY_Y), x % 4)
		if 1 <= x and x <= 8:	# only 8 purples
			_spawn_enemy(purple_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * x, PURPLE_ENEMY_Y), x % 4)
		_spawn_enemy(blue_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * x, BLUE_ENEMY_MIN_Y), x % 4)
		_spawn_enemy(blue_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * x, BLUE_ENEMY_MIN_Y + ENEMY_Y_DELTA), x % 4)
		_spawn_enemy(blue_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * x, BLUE_ENEMY_MIN_Y + 2 * ENEMY_Y_DELTA), x % 4)
	
	if extra_bosses > 0:
		var available_boss_positions = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
		var chosen_positions = [3, 6]
		for i in extra_bosses:
			var boss_position = available_boss_positions.pick_random()
			while boss_position in chosen_positions:
				boss_position = available_boss_positions.pick_random()
			_spawn_enemy(boss_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * boss_position, RED_ENEMY_Y - ENEMY_Y_DELTA - 5))
			chosen_positions.append(boss_position)


func _spawn_enemy(enemy_type: PackedScene, spawn_position: Vector2, starting_frame: int = 0) -> void:
	var enemy_instance = enemy_type.instantiate()
	enemy_instance.get_node("AnimatedSprite2D").frame = starting_frame
	enemy_instance.starting_frame = starting_frame
	enemy_instance.set_environment_details(spawn_position)
	get_tree().current_scene.add_child(enemy_instance)
	swarm_ships.append(enemy_instance)


func _on_swarm_timer_timeout() -> void:
	var ship = _pick_random_ship_from_swarm()
	var bosses = get_tree().get_nodes_in_group("BossEnemies")
	var bosses_remaining = 0
	for boss in bosses:
		if boss.phase == Globals.EnemyPhases.SWARM:
			bosses_remaining += 1

	if bosses_remaining > 0:
		while ship is RedEnemy:
			ship = _pick_random_ship_from_swarm()

	if ship.phase == Globals.EnemyPhases.SWARM:
		if ship is BossEnemy:
			create_convoy(ship.global_position, ship.rotation_direction, ship.reversed_flip, ship.get_instance_id())

		ship.attack()

	var t
	var player = get_tree().get_first_node_in_group("Player")
	if enemies_remaining <= MELEE_LIMIT and not player.destroyed:
		t = randf_range(1.0, 3.0)		# When in melee mode, make the enemies dive more frequently
		for enemy in get_tree().get_nodes_in_group("Enemy"):
			enemy.melee = true
	else:
		t = randf_range(2.0, 5.0)

	swarm_timer.stop()
	swarm_timer.set_wait_time(t)
	swarm_timer.start()


func _pick_random_ship_from_swarm() -> Node:
	var ship = swarm_ships.pick_random()
	while not ship:
		ship = swarm_ships.pick_random()
	return ship


func _reset_level() -> void:
	if len(swarm_timer.timeout.get_connections()) > 0:
		swarm_timer.timeout.disconnect(_on_swarm_timer_timeout)

	swarm_timer.stop()
	_spawn_enemies()
	#_spawn_enemy(boss_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * 3, RED_ENEMY_Y - ENEMY_Y_DELTA - 5), 0)
	#_spawn_enemy(red_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * 2, RED_ENEMY_Y), 0)
	#_spawn_enemy(red_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * 3, RED_ENEMY_Y), 0)
	#_spawn_enemy(red_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * 4, RED_ENEMY_Y), 0)
	#_spawn_enemy(purple_enemy_scene, Vector2(ENEMY_MIN_X + ENEMY_X_DELTA * 3, BLUE_ENEMY_MIN_Y), 0)
	#_spawn_enemy(purple_enemy_scene, Vector2(ENEMY_MIN_X + (enemy_max_x - ENEMY_MIN_X) * 0.5, BLUE_ENEMY_MIN_Y), 0)
	#_spawn_enemy(purple_enemy_scene, Vector2(enemy_max_x - ENEMY_X_DELTA * 3, BLUE_ENEMY_MIN_Y), 0)
	#_spawn_enemy(blue_enemy_scene, Vector2(enemy_max_x - ENEMY_X_DELTA * 3, BLUE_ENEMY_MIN_Y + ENEMY_Y_DELTA), 0)
	#_spawn_enemy(blue_enemy_scene, Vector2(enemy_max_x - ENEMY_X_DELTA * 4, BLUE_ENEMY_MIN_Y + ENEMY_Y_DELTA), 0)
	#_spawn_enemy(blue_enemy_scene, Vector2(enemy_max_x - ENEMY_X_DELTA * 5, BLUE_ENEMY_MIN_Y + ENEMY_Y_DELTA), 0)
	enemies_remaining = len(get_tree().get_nodes_in_group("Enemy"))
	swarm_timer.start()
	swarm_timer.timeout.connect(_on_swarm_timer_timeout)
