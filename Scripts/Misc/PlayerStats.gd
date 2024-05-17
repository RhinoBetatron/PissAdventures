class_name PlayerStats extends Node

@export var base_move_speed: float = 2500
@export var base_attack_duration: float = 0.8
@export var base_attack_damage: float = 10
@export var base_crit_chance: float = 0

var move_speed: float 
var attack_duration: float
var attack_damage: float
var crit_chance: float

func _ready() -> void:
	move_speed = base_move_speed
	attack_duration = base_attack_duration
	attack_damage = base_attack_damage
	crit_chance = base_crit_chance

func update_crit_chance(modifier: float):
	crit_chance += modifier
