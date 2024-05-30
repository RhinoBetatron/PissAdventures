class_name NinjaStarAttack extends RangedAttack

func _physics_process(delta: float) -> void:
	super(delta)
	move_projectile(delta)
