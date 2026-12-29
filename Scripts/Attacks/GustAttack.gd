class_name GustAttack extends ProjectileAttack

## A puff of air from the Leaf Blower: short range, goes through everything,
## fades as it goes.

func _ready() -> void:
	super()
	var fade: Tween = create_tween()
	fade.tween_property(self, "modulate:a", 0.2, lifetime)

## the node turns with its direction, so the sprite doesn't need flipping
func calculate_sprite_direction() -> void:
	pass
