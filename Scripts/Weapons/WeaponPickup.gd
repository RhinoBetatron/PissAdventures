class_name WeaponPickup extends Node

@export var weapon_area: Area2D
var weapon_type: int

signal weapon_pick_up(weapon_type: int)

func _ready() -> void:
	weapon_area.collision_layer = CollisionLayers.WEAPONS
	weapon_area.collision_mask = CollisionLayers.PLAYER_HURTBOX

func emit_weapon_pick_up_if_collides_with_player(_weapon_type: int) -> void:
	var colliding_areas = weapon_area.get_overlapping_areas()
	for area in colliding_areas:
		if area is HitboxComponent:
			weapon_pick_up.emit(_weapon_type)
			queue_free()
