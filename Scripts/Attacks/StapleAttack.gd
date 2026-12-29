class_name StapleAttack extends ProjectileAttack

## A staple from the Stapler. Sometimes pins what it hits in place for a
## moment; bosses are too big to pin.

@export var pin_chance: float = 0.35
@export var pin_time: float = 0.3

func inflict(hurtbox: HitboxComponent) -> void:
	var is_new_hit: bool = !hit_hurtboxes.has(hurtbox) and hurtbox.can_take_damage()
	var enemy := hurtbox.get_parent() as Enemy
	super(hurtbox)
	if is_new_hit and is_instance_valid(enemy) and !("boss_name" in enemy) and randf() < pin_chance:
		enemy.freeze(pin_time)

## the node turns with its direction, so the sprite doesn't need flipping
func calculate_sprite_direction() -> void:
	pass
