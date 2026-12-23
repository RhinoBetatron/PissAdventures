extends Node

var index: int = 0
var upgrades: Array[UpgradeData] = [
	load("res://CustomResources/UpgradeData/attack_damage_upgrade.tres"),
	load("res://CustomResources/UpgradeData/attack_speed_upgrade.tres"),
	load("res://CustomResources/UpgradeData/crit_chance_upgrade.tres"),
	load("res://CustomResources/UpgradeData/projectile_count_upgrade.tres"),
	load("res://CustomResources/UpgradeData/piercing_upgrade.tres"),
	load("res://CustomResources/UpgradeData/ricochet_upgrade.tres"),
	load("res://CustomResources/UpgradeData/homing_upgrade.tres"),
	load("res://CustomResources/UpgradeData/move_speed_upgrade.tres"),
	load("res://CustomResources/UpgradeData/duct_tape_upgrade.tres"),
	load("res://CustomResources/UpgradeData/expired_coupon_upgrade.tres"),
	load("res://CustomResources/UpgradeData/buy_one_get_one_upgrade.tres"),
	load("res://CustomResources/UpgradeData/price_tag_upgrade.tres"),
]

@export var rare_chance: float = 0.2
@export var legendary_chance: float = 0.05

func _ready() -> void:
	upgrades.shuffle()

func reset() -> void:
	index = 0
	upgrades.shuffle()

func get_random_upgrade() -> UpgradeData:
	if index >= upgrades.size():
		upgrades.shuffle()
		index = 0
	var result = upgrades[index]
	index += 1
	return result

func roll_rarity() -> UpgradeData.Rarity:
	var roll: float = randf()
	if roll < legendary_chance:
		return UpgradeData.Rarity.LEGENDARY
	if roll < legendary_chance + rare_chance:
		return UpgradeData.Rarity.RARE
	return UpgradeData.Rarity.COMMON
