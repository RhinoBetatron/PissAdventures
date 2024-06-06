class_name EnemyProjectileAttack extends ProjectileAttack

func _physics_process(delta: float) -> void:
	super(delta)
	move_projectile(delta)
