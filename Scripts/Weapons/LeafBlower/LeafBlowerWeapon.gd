class_name LeafBlowerWeapon extends Weapon

## Blows a short cone of gusts: barely any damage, but it shoves enemies back
## hard, into walls, spikes and each other.

## angle between the gusts of one blow
@export var cone_angle: float = 0.3

func fire_volley(stats: WeaponStats, attack_starting_point: Vector2, exit_angle: float) -> void:
	for offset in [-cone_angle, 0.0, cone_angle]:
		super(stats, attack_starting_point, exit_angle + offset)
