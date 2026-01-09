extends Node

const FRAME_TIME: float = 0.4	# Enemy animations run at 2.5 FPS, so each frame is 0.4 secs in length

var frame_elapsed: float = 0.0


func _ready() -> void:
	frame_elapsed = 0.0


func _process(delta: float) -> void:
	frame_elapsed += delta
	if frame_elapsed >= FRAME_TIME:
		Globals.master_frame = (Globals.master_frame + 1) % 4	# enemy animations contain 4 frames
		frame_elapsed -= FRAME_TIME
	Globals.master_frame_progress = frame_elapsed / FRAME_TIME
