class_name WeaponManger extends Node

var weapons: Dictionary = {
	Global.WeaponType.BEE_GUN: preload("res://Scenes/Weapons/bee_weapon.tscn") as PackedScene,
	Global.WeaponType.REVOLVER: preload("res://Scenes/Weapons/revolver_weapon.tscn") as PackedScene
	}

@export var player: Player

func _ready() -> void:
	assign_weapon(Global.WeaponType.REVOLVER)
	
func assign_weapon(weapon_type: int):
	var weapon: Weapon = weapons[weapon_type].instantiate() as Weapon
	add_sibling.call_deferred(weapon)
	await weapon.ready
	player.set_weapon(weapon)

func _on_weapon_spawner_pick_up(weapon_type: int) -> void:
	print('success', weapon_type)
	assign_weapon(weapon_type)
