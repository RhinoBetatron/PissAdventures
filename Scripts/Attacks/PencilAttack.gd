class_name PencilAttack extends ProjectileAttack

func _ready() -> void:
	super()
	scale = scale + Vector2(randf_range(0, 2), randf_range(0, 2))
	rotation_degrees = rotation_degrees + randf_range(-3, 3)

func _physics_process(delta: float) -> void:
	super(delta)
	move_projectile(delta)
