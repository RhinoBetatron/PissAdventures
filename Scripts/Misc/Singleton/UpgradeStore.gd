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
	load("res://CustomResources/UpgradeData/move_speed_upgrade.tres")
]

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
