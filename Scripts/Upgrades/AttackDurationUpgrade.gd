class_name AttackDurationUpgrade extends Upgrade

var modifier_attack_duration: float = 0.1

func _physics_process(_delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_attack_duration)
