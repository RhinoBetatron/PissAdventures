class_name RangedAttack extends Attack

func check_collision(damage: int) -> void:
	var colliding_bodies = area.get_overlapping_bodies()
	for	 body in colliding_bodies:
		if	!(body is Player):
			if body is Enemy:
				body.take_damage(damage)
			queue_free()

func move_projectile(delta: float) -> void:
	position += Vector2.RIGHT.rotated(global_rotation) * speed * delta
