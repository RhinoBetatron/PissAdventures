class_name AttackDamageUpgrade extends Upgrade

var modifier_attack_damage: float = 4.0

func _physics_process(_delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_attack_damage)
