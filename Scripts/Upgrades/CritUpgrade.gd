class_name CritUpgrade extends Upgrade

var modifier_crit_add: float = 5.0
var stats: PlayerStats

func _physics_process(delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_crit_add)
	
