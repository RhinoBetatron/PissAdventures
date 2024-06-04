class_name FishAttackAoe extends AoeAttack

signal ended

func end() -> void:
	ended.emit()
