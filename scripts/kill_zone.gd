extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.name == "PlayerShot":
		body.is_fired = false
		body.position.y = 892
		body.emit_signal("reset")
	elif body.name == "EnemyShot":
		#body.position.y = 400
		body.queue_free()
	else:
		print("Something else")
