class_name CritUpgrade extends Upgrade

var modifier_crit_add: float = 0.05

func _physics_process(_delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_crit_add)
