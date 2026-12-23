class_name PlayerStats extends Node

@export var base_move_speed: float = 41.67
@export var base_attack_duration: float = 0.8
@export var base_attack_damage: float = 10.0
@export var base_crit_chance: float = 0.0
@export var base_crit_modifier: float = 2.0
@export var base_projectile_count: int = 1
@export var base_projectile_spread: float = 0.2
@export var base_pierce_count: int = 0
@export var base_has_ricochet: bool = false
@export var base_ricochet_count: int = 0
@export var base_has_homing: bool = false
@export var base_homing_distance: float = 0

var move_speed: float 
var attack_duration: float
var attack_damage: float
var crit_chance: float
var crit_modifier: float
var projectile_count: int
var projectile_spread: float
var pierce_count: int
var has_ricochet: bool
var ricochet_count: int
var has_homing: bool
var homing_distance: float
## distance at which pickups start flying to you
var pickup_radius: float = 40.0
## projectiles split into this many fragments when they break on a wall
var wall_split_count: int = 0
## crits splash this fraction of their damage onto nearby enemies
var crit_explosion_ratio: float = 0.0
## every Nth shot fires twice, see get_bogo_interval()
var bogo_stacks: int = 0
## enemies you hit take this much extra damage for a few seconds
var price_tag_bonus: float = 0.0

func _ready() -> void:
	move_speed = base_move_speed
	attack_duration = base_attack_duration
	attack_damage = base_attack_damage * SaveData.get_damage_multiplier()
	crit_chance = base_crit_chance
	crit_modifier = base_crit_modifier
	projectile_count = base_projectile_count
	projectile_spread = base_projectile_spread
	pierce_count = base_pierce_count
	has_ricochet = base_has_ricochet
	ricochet_count = base_ricochet_count
	has_homing = base_has_homing
	homing_distance = base_homing_distance
	pickup_radius *= SaveData.get_pickup_radius_multiplier()

func update_move_speed(modifier: float):
	move_speed += modifier

func update_attack_duration(modifier: float):
	attack_duration -= modifier

func update_attack_damage(modifier: float):
	attack_damage += modifier

func update_crit_chance(modifier: float):
	crit_chance += modifier

func update_crit_modifier(modifier: float):
	crit_modifier += modifier

func update_projectile_count(modifier: float):
	projectile_count += roundi(modifier)
	
func update_projectile_spread(modifier: float):
	projectile_spread += modifier

func update_pierce_count(modifier: float):
	pierce_count += roundi(modifier)

func update_ricochet_count(modifier: float):
	ricochet_count += roundi(modifier)
		
func update_homing(modifier: float):
	if modifier == 0:
		return
	elif has_homing:
		homing_distance += modifier
	else:
		has_homing = true
		homing_distance += modifier



func update_wall_split_count(modifier: float):
	# the first pick splits into 2, each further pick adds another fragment
	var picks: int = maxi(roundi(modifier), 1)
	wall_split_count = (wall_split_count if wall_split_count > 0 else 1) + picks

func update_crit_explosion_ratio(modifier: float):
	crit_explosion_ratio += modifier

func update_bogo_stacks(modifier: float):
	bogo_stacks += maxi(roundi(modifier), 1)

func update_price_tag_bonus(modifier: float):
	price_tag_bonus += modifier

## 0 = off, otherwise every Nth shot fires twice (7, 5, 3, then every 2nd)
func get_bogo_interval() -> int:
	if bogo_stacks <= 0: return 0
	return maxi(2, 9 - 2 * bogo_stacks)
