class_name Attack extends Node2D

@export var sprite: Sprite2D
@export var area: Area2D
@export var speed: int
@export var damage: int
@export var lifetime: float
@export var cooldown: float
@export var crit_chance: float
@export var crit_modifier: float = 2.0
var is_on_cooldown: bool

func inflict(attack: Attack) -> void:
	var colliding_areas = area.get_overlapping_areas()
	for	 area in colliding_areas:
		if area is HitboxComponent:
			area.take_damage(attack)
			if attack is RangedAttack:
				queue_free()


