class_name ExperienceHook extends Node

@export var lerp_weight: float = 4.0
@export var exp_modifier: float = 1.0

signal lvl_up

## lerped XP value
var experience: int = 0:
	set(value):
		if experience == value: return
		experience = value
		check_for_level_up()
## intermediate float XP value
var f_exp: float = 0.0
## instant XP value
var real_exp: int = 0
## XP needed for level up
@onready var lvl_up_exp: int = get_lvl_up_exp_increment(0)
var base_lvl_up_exp_increment: int = 300
var lvl_factor: int = 20
var lvl: int = 0

func _process(delta: float) -> void:
	f_exp = lerp(f_exp, float(real_exp), lerp_weight * delta)
	experience = roundi(f_exp)

func level_up() -> void:
	lvl += 1
	lvl_up.emit()
	lvl_up_exp += get_lvl_up_exp_increment(lvl)

func gain_exp(amount: int) -> void:
	real_exp += int(amount * exp_modifier * FloorEvent.xp_multiplier(RunState.floor_event))

func check_for_level_up() -> void:
	if experience >= lvl_up_exp:
		level_up()

func get_normalized_exp() -> float:
	var local_exp: int = experience
	if lvl > 0:
		local_exp -= (lvl_up_exp - get_lvl_up_exp_increment(lvl))
	var local_lvl_up_exp: int = get_lvl_up_exp_increment(lvl)

	return float(local_exp) / float(local_lvl_up_exp)

func get_lvl_up_exp_increment(n: int) -> int:
	return base_lvl_up_exp_increment + (lvl_factor * n)

## chance for an enemy to also drop a coupon
@export var coupon_drop_chance: float = 0.3
@export var elite_coupons: int = 3
## chance for a regular enemy to drop an item; elites always drop one
@export var item_drop_chance: float = 0.02
## chance for an elite to drop a vault key as well
@export var elite_key_chance: float = 0.25

func _on_spawner_enemy_spawned(enemy: Enemy) -> void:
	enemy._die.connect(drop_loot.bind(enemy))

## experience comes as gems the player has to collect
func drop_loot(experience: int, enemy: Enemy) -> void:
	RunState.enemies_killed += 1
	var at: Vector2 = enemy.global_position
	var parent: Node = enemy.get_parent()
	if experience > 0:
		spawn_pickup(parent, at, Pickup.create(Pickup.Kind.EXPERIENCE, experience, gain_exp))
	if enemy.is_elite:
		var coupons: int = elite_coupons * (EliteAffix.THRIFTY_COUPON_MULTIPLIER if EliteAffix.has_affix(enemy, EliteAffix.Affix.THRIFTY) else 1)
		spawn_pickup(parent, at, Pickup.create(Pickup.Kind.COUPON, coupons, RunState.add_coupons))
	elif randf() < FloorEvent.enemy_coupon_chance(RunState.floor_event, coupon_drop_chance):
		spawn_pickup(parent, at, Pickup.create(Pickup.Kind.COUPON, 1, RunState.add_coupons))
	if enemy.is_elite and randf() < elite_key_chance:
		spawn_pickup(parent, at, Pickup.create(Pickup.Kind.KEY, 1, Callable()))
	if enemy.is_elite or randf() < item_drop_chance:
		var item_pickup := ItemPickup.create(Catalog.roll_found(enemy.is_elite))
		parent.add_child.call_deferred(item_pickup)
		item_pickup.position = at

func spawn_pickup(parent: Node, at: Vector2, pickup: Pickup) -> void:
	parent.add_child.call_deferred(pickup)
	pickup.position = at
