class_name RangedAttack extends Attack

var projectile_count: int = 1

func move_projectile(delta: float) -> void:
	position += Vector2.RIGHT.rotated(global_rotation) * speed * delta
