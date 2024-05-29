class_name CactusWeaponPickup extends WeaponPickup

func _physics_process(_delta: float) -> void:
	emit_weapon_pick_up_if_collides_with_player(Global.WeaponType.CACTUS_GUN)

