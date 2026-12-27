extends Node

## State that lasts for one run: which floor you're on, your coupons and
## the seed every floor of the run is generated from.

## every third floor ends in a boss
const FLOORS_PER_ACT: int = 3

var current_floor: int = 1
var coupons: int = 0
var run_seed: int = 0
## the current floor's twist, picked when the floor is generated
var floor_event: FloorEvent.Type = FloorEvent.Type.NONE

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

func _ready() -> void:
	run_seed = randi()

## the same run seed and floor always generate the same layout
func get_floor_seed() -> int:
	return hash([run_seed, current_floor])

func is_boss_floor() -> bool:
	return current_floor % FLOORS_PER_ACT == 0

func get_act() -> int:
	@warning_ignore("integer_division")
	return (current_floor - 1) / FLOORS_PER_ACT

func advance_floor() -> void:
	current_floor += 1
	floor_changed.emit(current_floor)

## enemy health multiplier for the current floor
func get_enemy_health_multiplier() -> float:
	return (1.0 + 0.25 * (current_floor - 1)) * SaveData.get_debt_health_multiplier() \
		* FloorEvent.enemy_health_multiplier(floor_event)

func reset() -> void:
	current_floor = 1
	coupons = 0
	run_seed = randi()
	floor_event = FloorEvent.Type.NONE
