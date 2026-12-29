class_name WeaponManager extends Node

## Keeps one Weapon node for every weapon in the player's backpack, fanned
## out around the weapon slot, and hands each one its stats.

const WEAPON_SCENES: Dictionary = {
	Global.WeaponType.REVOLVER: preload("res://Scenes/Weapons/RevolverWeapon/revolver_weapon.tscn"),
	Global.WeaponType.BEE_GUN: preload("res://Scenes/Weapons/BeeWeapon/bee_weapon.tscn"),
	Global.WeaponType.FISH_GUN: preload("res://Scenes/Weapons/FishWeapon/fish_weapon.tscn"),
	Global.WeaponType.PENCIL_GUN: preload("res://Scenes/Weapons/PencilWeapon/pencil_weapon.tscn"),
	Global.WeaponType.CACTUS_GUN: preload("res://Scenes/Weapons/CactusWeapon/cactus_weapon.tscn"),
	Global.WeaponType.SNIPER_GUN: preload("res://Scenes/Weapons/SniperWeapon/sniper_weapon.tscn"),
	Global.WeaponType.LEAF_BLOWER: preload("res://Scenes/Weapons/LeafBlower/leaf_blower_weapon.tscn"),
	Global.WeaponType.STAPLER: preload("res://Scenes/Weapons/Stapler/stapler_weapon.tscn"),
	Global.WeaponType.FRISBEE: preload("res://Scenes/Weapons/Frisbee/frisbee_weapon.tscn"),
}
## gap between weapons when holding several
const FAN_SPACING: float = 5.0

@export var player: Player

## InventoryItem -> Weapon
var weapons: Dictionary = {}

func _ready() -> void:
	player.weapon_manager = self

## adds and removes Weapon nodes to match the backpack and updates their stats
func sync(result: Backpack.Result) -> void:
	var items: Array[InventoryItem] = player.backpack.get_weapons()
	for item in weapons.keys():
		if !items.has(item):
			weapons[item].queue_free()
			weapons.erase(item)
	for item in items:
		if !weapons.has(item):
			var weapon: Weapon = WEAPON_SCENES[item.data.weapon_type].instantiate()
			weapons[item] = weapon
			get_parent().add_child(weapon)
		weapons[item].stats = WeaponStats.build(item.level, result.get_weapon_mods(item))
	arrange(items)

func arrange(items: Array[InventoryItem]) -> void:
	for i in items.size():
		weapons[items[i]].position = Vector2(0, (i - (items.size() - 1) / 2.0) * FAN_SPACING)

func get_weapon(item: InventoryItem) -> Weapon:
	return weapons.get(item)

## the first weapon in the backpack
func get_primary() -> Weapon:
	if player.backpack == null: return null
	var items: Array[InventoryItem] = player.backpack.get_weapons()
	return weapons.get(items[0]) if !items.is_empty() else null
