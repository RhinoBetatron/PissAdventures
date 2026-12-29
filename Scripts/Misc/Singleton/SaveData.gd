extends Node

## Progress that lasts between runs: banked coupons, unlocks, permanent buffs
## and Debt (difficulty) levels. Stored in user:// as a ConfigFile.

enum Buff {
	DAMAGE,
	MAX_HEALTH,
	PICKUP_RADIUS,
	REROLLS,
}

const BUFF_INFO: Dictionary = {
	Buff.DAMAGE: {"name": "SHARPER JUNK", "description": "+5% damage", "max_rank": 5, "base_cost": 20},
	Buff.MAX_HEALTH: {"name": "THICK SKIN", "description": "+10 max health", "max_rank": 5, "base_cost": 20},
	Buff.PICKUP_RADIUS: {"name": "MAGNET", "description": "+15% pickup radius", "max_rank": 3, "base_cost": 15},
	Buff.REROLLS: {"name": "SECOND OPINION", "description": "+1 free reroll", "max_rank": 3, "base_cost": 30},
}

const STARTING_WEAPONS: Array = [Global.WeaponType.REVOLVER, Global.WeaponType.PENCIL_GUN, Global.WeaponType.CACTUS_GUN]
const WEAPON_PRICE: Dictionary = {
	Global.WeaponType.BEE_GUN: 30,
	Global.WeaponType.FISH_GUN: 40,
	Global.WeaponType.SNIPER_GUN: 60,
	Global.WeaponType.LEAF_BLOWER: 35,
	Global.WeaponType.STAPLER: 45,
	Global.WeaponType.FRISBEE: 50,
}
const WEAPON_NAME: Dictionary = {
	Global.WeaponType.REVOLVER: "REVOLVER",
	Global.WeaponType.BEE_GUN: "BEE GUN",
	Global.WeaponType.FISH_GUN: "FISH GUN",
	Global.WeaponType.PENCIL_GUN: "PENCIL",
	Global.WeaponType.CACTUS_GUN: "CACTUS GUN",
	Global.WeaponType.SNIPER_GUN: "SNIPER",
	Global.WeaponType.LEAF_BLOWER: "LEAF BLOWER",
	Global.WeaponType.STAPLER: "STAPLER",
	Global.WeaponType.FRISBEE: "FRISBEE",
}

const MAX_DEBT: int = 5
## what each Debt level adds, on top of the ones below it
const DEBT_RULES: Array[String] = [
	"",
	"Tougher enemies, more elites.",
	"Shop prices +25%.",
	"Rooms drop hearts half as often.",
	"Fight rooms have an extra wave.",
	"Start with 20 less max health.",
]
## reaching this floor on your highest Debt level unlocks the next one
const DEBT_UNLOCK_FLOOR: int = 4
## share of a run's coupons that gets banked, plus a bonus per floor reached
const BANK_SHARE: float = 0.25
const BANK_PER_FLOOR: int = 2

var save_path: String = "user://meta.cfg"
## tests turn this off so they never touch the real save
var persist: bool = true

var banked_coupons: int = 0
var unlocked_weapons: Array = STARTING_WEAPONS.duplicate()
var buff_ranks: Dictionary = {}
var debt_level: int = 0
var max_unlocked_debt: int = 0
var best_floor: int = 0
var last_banked: int = 0
## runs won by beating the final boss
var wins: int = 0
## one-time tips this save has already shown
var seen_hints: Array = []
## best floor reached on each day's Daily Run, by date
var daily_best: Dictionary = {}
## "item:<id>" and "enemy:<scene name>" for everything met, for the Codex
var seen: Dictionary = {}
## id of the character picked on the select screen
var selected_character: StringName = &"clerk"
## 0-1, applied to the Sfx and Music buses by Audio
var sfx_volume: float = 0.8
var music_volume: float = 0.6

signal changed

func _ready() -> void:
	load_save()
	PlayerRegistry.all_players_down.connect(_on_run_ended)

func get_buff_rank(buff: Buff) -> int:
	return buff_ranks.get(buff, 0)

func get_buff_cost(buff: Buff) -> int:
	return BUFF_INFO[buff].base_cost * (get_buff_rank(buff) + 1)

func is_buff_maxed(buff: Buff) -> bool:
	return get_buff_rank(buff) >= BUFF_INFO[buff].max_rank

func buy_buff(buff: Buff) -> bool:
	if is_buff_maxed(buff) or !spend(get_buff_cost(buff)): return false
	buff_ranks[buff] = get_buff_rank(buff) + 1
	save()
	return true

func is_weapon_unlocked(weapon_type: int) -> bool:
	return unlocked_weapons.has(weapon_type)

func buy_weapon(weapon_type: int) -> bool:
	if is_weapon_unlocked(weapon_type) or !WEAPON_PRICE.has(weapon_type): return false
	if !spend(WEAPON_PRICE[weapon_type]): return false
	unlocked_weapons.append(weapon_type)
	save()
	return true

func select_character(id: StringName) -> void:
	selected_character = id
	save()

func has_seen_hint(id: StringName) -> bool:
	return seen_hints.has(id)

func mark_hint_seen(id: StringName) -> void:
	if seen_hints.has(id): return
	seen_hints.append(id)
	save()

## for the Codex; saved with the next save
func mark_seen(key: String) -> void:
	if !seen.has(key):
		seen[key] = true

func has_seen(key: String) -> bool:
	return seen.has(key)

func record_win() -> void:
	wins += 1
	save()

func set_debt_level(level: int) -> void:
	debt_level = clampi(level, 0, max_unlocked_debt)
	save()

func spend(amount: int) -> bool:
	if banked_coupons < amount: return false
	banked_coupons -= amount
	return true

## coupons banked for a finished run; `from_floor` skips floors that were
## already banked (when winning, before dying in endless)
func get_bank_amount(run_coupons: int, floor_reached: int, from_floor: int = 0) -> int:
	return int(run_coupons * BANK_SHARE) + BANK_PER_FLOOR * (floor_reached - from_floor)

func _on_run_ended() -> void:
	bank_run(RunState.coupons - RunState.banked_coupons_mark, RunState.current_floor, RunState.banked_floor_mark)

func bank_run(run_coupons: int, floor_reached: int, from_floor: int = 0) -> void:
	last_banked = get_bank_amount(run_coupons, floor_reached, from_floor)
	banked_coupons += last_banked
	best_floor = maxi(best_floor, floor_reached)
	if RunState.is_daily:
		daily_best[RunState.daily_date] = maxi(daily_best.get(RunState.daily_date, 0), floor_reached)
	elif floor_reached >= DEBT_UNLOCK_FLOOR and debt_level == max_unlocked_debt:
		max_unlocked_debt = mini(max_unlocked_debt + 1, MAX_DEBT)
	save()

#region Run modifiers
func get_damage_multiplier() -> float:
	return 1.0 + 0.05 * get_buff_rank(Buff.DAMAGE)

func get_bonus_max_health() -> int:
	return 10 * get_buff_rank(Buff.MAX_HEALTH) - get_debt_health_penalty()

func get_pickup_radius_multiplier() -> float:
	return 1.0 + 0.15 * get_buff_rank(Buff.PICKUP_RADIUS)

func get_bonus_rerolls() -> int:
	return get_buff_rank(Buff.REROLLS)

## the Debt level in play: Daily Runs are the same for everyone, so none
func get_active_debt() -> int:
	return 0 if RunState.is_daily else debt_level

## each Debt level: +15% enemy health, +5% elite chance, +10% wave size
func get_debt_health_multiplier() -> float:
	return 1.0 + 0.15 * get_active_debt()

func get_debt_elite_bonus() -> float:
	return 0.05 * get_active_debt()

func get_debt_wave_multiplier() -> float:
	return 1.0 + 0.1 * get_active_debt()

## the rules from DEBT_RULES that apply at the active level
func get_debt_price_multiplier() -> float:
	return 1.25 if get_active_debt() >= 2 else 1.0

func get_debt_heart_multiplier() -> float:
	return 0.5 if get_active_debt() >= 3 else 1.0

func get_debt_extra_waves() -> int:
	return 1 if get_active_debt() >= 4 else 0

func get_debt_health_penalty() -> int:
	return 20 if get_active_debt() >= 5 else 0

## every rule up to `level`, for the Pawn Shop
static func get_debt_rules_text(level: int) -> String:
	var rules: PackedStringArray = []
	for i in range(1, level + 1):
		rules.append(DEBT_RULES[i])
	return " ".join(rules) if !rules.is_empty() else "No debt. Enjoy it while it lasts."
#endregion

#region Persistence
func save() -> void:
	changed.emit()
	if !persist: return
	var config := ConfigFile.new()
	config.set_value("meta", "banked_coupons", banked_coupons)
	config.set_value("meta", "unlocked_weapons", unlocked_weapons)
	config.set_value("meta", "buff_ranks", buff_ranks)
	config.set_value("meta", "debt_level", debt_level)
	config.set_value("meta", "max_unlocked_debt", max_unlocked_debt)
	config.set_value("meta", "best_floor", best_floor)
	config.set_value("meta", "selected_character", selected_character)
	config.set_value("meta", "wins", wins)
	config.set_value("meta", "seen_hints", seen_hints)
	config.set_value("meta", "daily_best", daily_best)
	config.set_value("meta", "seen", seen)
	config.set_value("settings", "sfx_volume", sfx_volume)
	config.set_value("settings", "music_volume", music_volume)
	config.save(save_path)

func load_save() -> void:
	var config := ConfigFile.new()
	if config.load(save_path) != OK: return
	banked_coupons = config.get_value("meta", "banked_coupons", 0)
	unlocked_weapons = config.get_value("meta", "unlocked_weapons", STARTING_WEAPONS.duplicate())
	buff_ranks = config.get_value("meta", "buff_ranks", {})
	debt_level = config.get_value("meta", "debt_level", 0)
	max_unlocked_debt = config.get_value("meta", "max_unlocked_debt", 0)
	best_floor = config.get_value("meta", "best_floor", 0)
	selected_character = config.get_value("meta", "selected_character", &"clerk")
	wins = config.get_value("meta", "wins", 0)
	seen_hints = config.get_value("meta", "seen_hints", [])
	daily_best = config.get_value("meta", "daily_best", {})
	seen = config.get_value("meta", "seen", {})
	sfx_volume = config.get_value("settings", "sfx_volume", 0.8)
	music_volume = config.get_value("settings", "music_volume", 0.6)

## back to a fresh save (used by tests)
func wipe() -> void:
	banked_coupons = 0
	unlocked_weapons = STARTING_WEAPONS.duplicate()
	buff_ranks = {}
	debt_level = 0
	max_unlocked_debt = 0
	best_floor = 0
	last_banked = 0
	selected_character = &"clerk"
	wins = 0
	seen_hints = []
	daily_best = {}
	seen = {}
	save()
#endregion
