class_name PencilAttack extends RangedAttack

func _ready() -> void:
	scale = scale + Vector2(randf_range(0, 2), randf_range(0, 2))

func _physics_process(delta: float) -> void:
	super(delta)
	inflict(self)
	move_projectile(delta)
