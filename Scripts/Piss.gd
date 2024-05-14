class_name Piss extends RangedAttack

func _physics_process(delta: float) -> void:
	check_collision(damage)
	move_projectile(delta)
