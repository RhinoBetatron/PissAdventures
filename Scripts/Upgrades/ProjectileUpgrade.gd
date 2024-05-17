class_name ProjectileUpgrade extends Upgrade

var modifier_projectile_add: float = 1.0
var stats: PlayerStats

func _physics_process(delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_projectile_add)
