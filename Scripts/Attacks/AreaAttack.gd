class_name AreaAttack extends Attack

func _physics_process(delta: float) -> void:
	inflict(self)
