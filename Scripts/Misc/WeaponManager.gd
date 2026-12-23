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
signal weapon_leveled_up(level: int)

var current_type: int = -1

func _ready() -> void:
	player.weapon_manager = self
	assign_weapon(start_weapon)
	
func assign_weapon(weapon_type: int):
	if weapon_type == current_type and is_instance_valid(player.weapon):
		if player.weapon.level_up():
			weapon_leveled_up.emit(player.weapon.level)
			DamageNumbers.display_text("LV %d" % player.weapon.level, player.global_position + Vector2(0, -16), Color("#7cf"))
		return
	current_type = weapon_type
	is_picking_up.emit(true)
	var weapon: Weapon = weapons[weapon_type].instantiate() as Weapon
	add_sibling.call_deferred(weapon)
	await weapon.ready
	player.set_weapon(weapon)
	is_picking_up.emit(false)
