class_name PlayerStats extends Node

@export var base_move_speed: float = 2500
@export var base_attack_duration: float = 0.8
@export var base_attack_damage: float = 10
@export var base_crit_chance: float = 0
@export var base_projectile_count: int = 1

var move_speed: float 
var attack_duration: float
var attack_damage: float
var crit_chance: float
var projectile_count: int

func _ready() -> void:
	move_speed = base_move_speed
	attack_duration = base_attack_duration
	attack_damage = base_attack_damage
	crit_chance = base_crit_chance
	projectile_count = base_projectile_count

func update_move_speed(modifier: float):
	print("move_speed: " + str(move_speed))
	move_speed += modifier
	print("updated_move_speed: " + str(move_speed))

func update_attack_duration(modifier: float):
	print("attack_duration: " + str(attack_duration))
	attack_duration -= modifier
	print("updated_attack_duration: " + str(attack_duration))

func update_attack_damage(modifier: float):
	print("attack_damage: " + str(attack_damage))
	attack_damage += modifier
	print("updated_attack_damage: " + str(attack_damage))

func update_crit_chance(modifier: float):
	print("crit_chance: " + str(crit_chance))
	crit_chance += modifier
	print("updated_crit_chance: " + str(crit_chance))

func update_projectile_count(modifier: float):
	print("projectile_count: " + str(projectile_count))
	projectile_count += int(modifier) 
	print("updated_projectile_count: " + str(projectile_count))
