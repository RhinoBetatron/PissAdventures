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

func _ready() -> void:
	move_speed = base_move_speed
	attack_duration = base_attack_duration
	attack_damage = base_attack_damage
	crit_chance = base_crit_chance
	crit_modifier = base_crit_modifier
	projectile_count = base_projectile_count
	projectile_spread = base_projectile_spread
	pierce_count = base_pierce_count
	has_ricochet = base_has_ricochet
	ricochet_count = base_ricochet_count
	has_homing = base_has_homing
	homing_distance = base_homing_distance
	Global.player_stats = self as PlayerStats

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


