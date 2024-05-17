class_name NinjaStarAttack extends RangedAttack

func _physics_process(delta: float) -> void:
	inflict(self)
	move_projectile(delta)

func set_crit_chance(_crit_chance: float) -> void:
	self.crit_chance = _crit_chance
