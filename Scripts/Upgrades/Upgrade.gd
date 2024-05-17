class_name Upgrade extends Node2D

@export var upgrade_area: Area2D

enum UpgradeType {
	MoveSpeed,
	AttackDuration,
	AttackDamage,
	CritChance,
	ProjectileCount,
}

signal upgrade_pick_up(upgrade_modifier: float)

func emit_upgrade_if_collides_with_player(upgrade_modifier: float) -> void:
	var colliding_areas = upgrade_area.get_overlapping_areas()
	for area in colliding_areas:
		if area is HitboxComponent:
			upgrade_pick_up.emit(upgrade_modifier)
			queue_free()
