class_name WeaponPickup extends Node2D

@export var weapon_area: Area2D
@export var weapon_type: Global.WeaponType

signal weapon_pick_up(weapon_type: int, player: Player)

func _ready() -> void:
	weapon_area.collision_layer = CollisionLayers.WEAPONS
	weapon_area.collision_mask = CollisionLayers.PLAYER_HURTBOX

func _physics_process(_delta: float) -> void:
	for area in weapon_area.get_overlapping_areas():
		if area is HitboxComponent and area.get_parent() is Player and area.get_parent().alive:
			weapon_pick_up.emit(weapon_type, area.get_parent())
			queue_free()
			return
