class_name BeeWeapon extends Weapon

func spawn_attack(stats: PlayerStats) -> void:
	super(stats)
	$AttackAnimationPlayer.play("attack")
