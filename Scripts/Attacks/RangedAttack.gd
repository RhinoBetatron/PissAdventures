class_name RangedAttack extends Attack

@export var is_ricochet: bool = false
@export var ricochet_count: int = 0

@export var pierce_count: int = 0

@export var is_homing: bool = false
@export var homing_force: float = 200.0
@export var homing_distance: float = 60.0

func update_pierce_count(_pierce_count: int) -> void:
	pierce_count += _pierce_count

func set_is_ricochet() -> void:
	is_ricochet = true

func update_ricochet_count(modifier: float):
	if is_ricochet:
		ricochet_count += roundi(modifier)
	else:
		is_ricochet = true
		
func update_homing(modifier: float):
	if is_homing:
		homing_distance += modifier
	else:
		is_homing = true
