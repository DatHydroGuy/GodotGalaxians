extends Node

@warning_ignore("unused_signal")
signal score_points(amount: int)
@warning_ignore("unused_signal")
signal next_level()
@warning_ignore("unused_signal")
signal escaped_boss()

enum Enemies {BLUE, PURPLE, RED, BOSS}
enum Bullets {ENEMY, PLAYER}
enum EnemyPhases {SWARM, FLIP, DIVE1, DIVE2, MELEE, DEAD, RESET}

const CLOSEST_ESCORT_RADIUS: int = 45
const FURTHEST_ESCORT_RADIUS: int = 65
const VIEWPORT_WIDTH: int = 750
const VIEWPORT_HEIGHT: int = 1000
const PLAYER_SPAWN_POSITION: Vector2 = Vector2(375.0, 925.0)
const EXTRA_LIFE: int = 7000

var master_frame: int = 0
var master_frame_progress: float = 0

#region DEBUG FUNCTIONS
#func print_curve_stats(curve: Curve2D) -> void:
	#print(str(curve))
	#print(str(curve.point_count))
	#for i in curve.point_count:
		#print(str(curve.get_point_in(i)))
		#print(str(curve.get_point_position(i)))
		#print(str(curve.get_point_out(i)))
#endregion
