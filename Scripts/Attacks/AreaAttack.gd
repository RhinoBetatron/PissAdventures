class_name AreaAttack extends Attack

func _physics_process(_delta: float) -> void:
	inflict(self)
