class_name NinjaStarAttack extends ProjectileAttack

func _physics_process(delta: float) -> void:
	super(delta)
	move_projectile(delta)
