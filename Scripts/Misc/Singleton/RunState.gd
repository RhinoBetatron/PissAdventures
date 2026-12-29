extends Node

## State that lasts for one run: which floor you're on, your coupons and
## the seed every floor of the run is generated from.

## every third floor ends in a boss
const FLOORS_PER_ACT: int = 3
## beating this floor's boss (the third act's) wins the run; you can keep
## going afterwards for fun
const FINAL_FLOOR: int = 9

var current_floor: int = 1
var coupons: int = 0
## opens vaults
var keys: int = 0
var run_seed: int = 0
## a Daily Run: same floors and character for everyone on the same day.
## Set by the menu before the run loads; a normal run clears it.
var is_daily: bool = false
var daily_date: String = ""
## the current floor's twist, picked when the floor is generated
var floor_event: FloorEvent.Type = FloorEvent.Type.NONE

#region Stats for the end screens
var run_time: float = 0.0
var rooms_cleared: int = 0
var enemies_killed: int = 0
var items_found: int = 0
var is_won: bool = false
## what winning already banked, so dying later in endless doesn't count it twice
var banked_coupons_mark: int = 0
var banked_floor_mark: int = 0
#endregion

signal floor_changed(current_floor: int)
signal coupons_changed(coupons: int)
signal keys_changed(keys: int)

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

func add_key() -> void:
	keys += 1
	keys_changed.emit(keys)

## false (and nothing used) if there's no key
func use_key() -> bool:
	if keys <= 0: return false
	keys -= 1
	keys_changed.emit(keys)
	return true

func advance_floor() -> void:
	current_floor += 1
	floor_changed.emit(current_floor)

## enemies get this much more health every floor
const HEALTH_PER_FLOOR: float = 0.2

## enemy health multiplier for the current floor
func get_enemy_health_multiplier() -> float:
	return (1.0 + HEALTH_PER_FLOOR * (current_floor - 1)) * SaveData.get_debt_health_multiplier() \
		* FloorEvent.enemy_health_multiplier(floor_event)

func reset() -> void:
	current_floor = 1
	coupons = 0
	keys = 0
	run_seed = get_daily_seed(daily_date) if is_daily else randi()
	if is_daily:
		# drops and rolls follow the same seed too, as far as timing allows
		seed(run_seed)
	floor_event = FloorEvent.Type.NONE
	run_time = 0.0
	rooms_cleared = 0
	enemies_killed = 0
	items_found = 0
	is_won = false
	banked_coupons_mark = 0
	banked_floor_mark = 0

static func get_today() -> String:
	return Time.get_date_string_from_system(true)

static func get_daily_seed(date: String) -> int:
	return hash("budget daily " + date)

func start_daily() -> void:
	is_daily = true
	daily_date = get_today()

func start_normal() -> void:
	is_daily = false

func get_stats_text() -> String:
	@warning_ignore("integer_division")
	var time: String = "%d:%02d" % [int(run_time) / 60, int(run_time) % 60]
	return "FLOOR %d    TIME %s    ROOMS %d    KILLS %d    ITEMS %d" % [current_floor, time, rooms_cleared, enemies_killed, items_found]
