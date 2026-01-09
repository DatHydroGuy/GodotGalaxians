extends Node2D

var player_scene: PackedScene = preload("res://scenes/player.tscn")
var swarm_manager_scene: PackedScene = preload("res://Scenes/swarm_manager.tscn")
var current_score: int
var high_score: int
var current_level: int
var current_lives: int
var extra_life: bool
var additional_bosses_to_add: int = 0
var player_instance: Node
var swarm_manager: Node

@onready var game_manager: Node = $GameManager
@onready var player_score: Label = $CanvasLayer/TopPanel/PlayerScore
@onready var hi_score: Label = $CanvasLayer/TopPanel/HiScore
@onready var player_lives: HBoxContainer = $CanvasLayer/BottomPanel/PlayerLives
@onready var level_flags: HBoxContainer = $CanvasLayer/BottomPanel/LevelFlags
@onready var middle_panel: Panel = $CanvasLayer/MiddlePanel


func _ready() -> void:
	Globals.score_points.connect(_on_enemy_destroyed)
	Globals.next_level.connect(_next_level)
	Globals.escaped_boss.connect(_on_escaped_boss)
	_reset_game()


func _reset_game() -> void:
	Engine.time_scale = 1.0
	current_level = 0
	high_score = load_high_score()
	hi_score.text = str(high_score)
	current_score = 0
	player_score.text = str(current_score)
	current_lives = 3
	extra_life = false
	_update_lives()
	_spawn_player()
	_next_level()


func _update_lives() -> void:
	var counter = current_lives - 1
	for life in player_lives.get_children():
		if counter > 0:
			life.visible = true
			counter -= 1
		else:
			life.visible = false


func _on_escaped_boss() -> void:
	additional_bosses_to_add += 1
	if additional_bosses_to_add > 8:
		additional_bosses_to_add = 8	# No more than 10 bosses


func _next_level() -> void:
	current_level += 1
	# set game speed using Engine.time_scale
	Engine.time_scale = 1.0 if current_level == 1 else 1.0 + (current_level - 1) * 0.01
	for level in level_flags.get_children():
		level.visible = false
	var counter = current_level
	if counter > 47:	# 48 is the maximum level displayed by flags
		for level in level_flags.get_children():
			level.visible = true
		level_flags.get_child(0).visible = false
	else:
		var tens_flags_start_index = 9
		while counter > 9:
			level_flags.get_child(tens_flags_start_index).visible = true
			tens_flags_start_index += 1
			counter -= 10
		for level in level_flags.get_children():
			if counter > 0:
				level.visible = true
				counter -= 1
	swarm_manager = swarm_manager_scene.instantiate()
	swarm_manager.setup(Globals.VIEWPORT_WIDTH, additional_bosses_to_add)
	swarm_manager.all_enemies_in_swarm.connect(_on_swarm_ready)
	add_child(swarm_manager)
	additional_bosses_to_add = 0


func _on_swarm_ready() -> void:
	if current_lives > 0:
		player_instance.respawn_player()
		if swarm_manager.swarm_timer.is_stopped():
			swarm_manager.swarm_timer.start()
	else:
		swarm_manager.swarm_timer.stop()
		if player_instance:
			player_instance.queue_free.call_deferred()


func _spawn_player() -> void:
	player_instance = player_scene.instantiate()
	player_instance.set_environment_details(Globals.VIEWPORT_WIDTH, Globals.PLAYER_SPAWN_POSITION)
	player_instance.player_destroyed.connect(_on_player_destroyed)
	add_child(player_instance)


func _on_player_destroyed() -> void:
	swarm_manager.reset_into_swarm()
	current_lives -= 1
	if current_lives == 0:
		#TODO: (optional) allow user to enter initials for high score (and store them)
		#TODO: (optional) store top 10 high scores?
		middle_panel.visible = true
	else:
		_update_lives()


func _on_enemy_destroyed(points: int) -> void:
	current_score += points
	player_score.text = str(current_score)
	if current_score > high_score:
		high_score = current_score
		hi_score.text = str(high_score)
	if current_score >= 7000 and not extra_life:
		current_lives += 1
		extra_life = true
		_update_lives()


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_high_score()
		get_tree().quit()


func save_high_score():
	var save_file = FileAccess.open("user://highscore.save", FileAccess.WRITE)
	save_file.store_32(high_score)


func load_high_score():
	if not FileAccess.file_exists("user://highscore.save"):
		return 0 # Error! We don't have a save to load.
	
	var saved_high_score: int
	var save_file = FileAccess.open("user://highscore.save", FileAccess.READ)
	while save_file.get_position() < save_file.get_length():
		saved_high_score = save_file.get_32()
	
	return saved_high_score


func _on_play_again_button_pressed() -> void:
	middle_panel.visible = false
	
	for enemy in get_tree().get_nodes_in_group("Enemy"):
		enemy.queue_free()
	
	if swarm_manager:
		remove_child(swarm_manager)
		swarm_manager.queue_free()

	_reset_game()


func _on_exit_button_pressed() -> void:
	get_tree().quit(0)
