class_name EyeBatEnemy extends Enemy

var offset = Vector2(0.0, -6.0)

func _physics_process(_delta: float) -> void:
	move_and_slide()

func spawn_attack(spawn_offset: Vector2 = Vector2.ZERO) -> void:
	if !is_attack_on_cooldown:
		super(offset)
