class_name AttackDamageUpgrade extends Upgrade

var modifier_attack_damage: float = 4.0
var stats: PlayerStats

func _physics_process(delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_attack_damage)
