extends Node

## State that lasts for one run: which floor you're on and your coupons.

var current_floor: int = 1
var coupons: int = 0

signal floor_changed(current_floor: int)
signal coupons_changed(coupons: int)

func add_coupons(amount: int) -> void:
	coupons += amount
	coupons_changed.emit(coupons)

## returns false (and spends nothing) if you can't afford it
func spend_coupons(amount: int) -> bool:
	if coupons < amount: return false
	coupons -= amount
	coupons_changed.emit(coupons)
	return true

func advance_floor() -> void:
	current_floor += 1
	floor_changed.emit(current_floor)

## enemy health multiplier for the current floor
func get_enemy_health_multiplier() -> float:
	return (1.0 + 0.25 * (current_floor - 1)) * SaveData.get_debt_health_multiplier()

func reset() -> void:
	current_floor = 1
	coupons = 0
