class_name EyeBatEnemy extends Enemy

func _physics_process(_delta: float) -> void:
	move_and_slide()

func spawn_attack() -> void:
	if !is_attack_on_cooldown:
		super()
