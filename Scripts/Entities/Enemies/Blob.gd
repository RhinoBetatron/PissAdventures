class_name Blob extends Enemy

func _physics_process(delta: float) -> void:
	move_with_knockback(delta)
