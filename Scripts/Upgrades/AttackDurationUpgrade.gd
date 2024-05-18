class_name AttackDurationUpgrade extends Upgrade

var modifier_attack_duration: float = 0.1
var stats: PlayerStats

func _physics_process(delta: float) -> void:
	emit_upgrade_if_collides_with_player(modifier_attack_duration)
