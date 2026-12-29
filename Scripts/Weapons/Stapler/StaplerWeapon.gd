class_name StaplerWeapon extends Weapon

## Fires staples in quick bursts. Staples sometimes pin an enemy in place
## for a moment (see StapleAttack).

@export var burst: int = 3
## seconds between the staples of one burst
@export var burst_gap: float = 0.07

func fire_volley(stats: WeaponStats, attack_starting_point: Vector2, exit_angle: float) -> void:
	for i in burst:
		if i > 0:
			await get_tree().create_timer(burst_gap, false).timeout
			if !is_inside_tree(): return
			# later staples follow the player and their aim
			attack_starting_point = attack_position.global_position
			exit_angle = (get_aim_position() - attack_starting_point).angle()
		super(stats, attack_starting_point, exit_angle)
