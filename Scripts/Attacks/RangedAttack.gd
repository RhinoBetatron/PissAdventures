class_name RangedAttack extends Attack

var projectile_count: int = 1

func _ready() -> void:
	if lifetime != -1:
		await get_tree().create_timer(lifetime, false).timeout
		queue_free()

func move_projectile(delta: float) -> void:
	position += Vector2.RIGHT.rotated(global_rotation) * speed * delta
