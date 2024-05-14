class_name Blob extends Enemy

func _physics_process(delta: float) -> void:
	set_movement(delta)
	move_and_slide()
