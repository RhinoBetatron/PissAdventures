class_name WeaponManager extends Node

var weapons: Dictionary = {
	Global.WeaponType.REVOLVER: preload("res://Scenes/Weapons/RevolverWeapon/revolver_weapon.tscn") as PackedScene,
	Global.WeaponType.BEE_GUN: preload("res://Scenes/Weapons/BeeWeapon/bee_weapon.tscn") as PackedScene,
	Global.WeaponType.FISH_GUN: preload("res://Scenes/Weapons/FishWeapon/fish_weapon.tscn") as PackedScene,
	Global.WeaponType.PENCIL_GUN: preload("res://Scenes/Weapons/PencilWeapon/pencil_weapon.tscn") as PackedScene,
	Global.WeaponType.CACTUS_GUN: preload("res://Scenes/Weapons/CactusWeapon/cactus_weapon.tscn") as PackedScene,
	Global.WeaponType.SNIPER_GUN: preload("res://Scenes/Weapons/SniperWeapon/sniper_weapon.tscn") as PackedScene,
	}

@export var player: Player
@export var start_weapon: Global.WeaponType

signal is_picking_up(value: bool)

func _ready() -> void:
	assign_weapon(start_weapon)
	
func assign_weapon(weapon_type: int):
	is_picking_up.emit(true)
	var weapon: Weapon = weapons[weapon_type].instantiate() as Weapon
	add_sibling.call_deferred(weapon)
	await weapon.ready
	player.set_weapon(weapon)
	is_picking_up.emit(false)

func _on_weapon_spawner_pick_up(weapon_type: int) -> void:
	assign_weapon(weapon_type)
