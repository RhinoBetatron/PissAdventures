class_name Piss extends RangedAttack
	
func _physics_process(delta: float) -> void:
	inflict(self)
	move_projectile(delta)
