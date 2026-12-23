class_name Attack extends Node2D

@export var damage: int
@export var damage_coefficient: float = 1.0
@export var lifetime: float
@export var is_player_attack: bool = false

var last_position: Vector2
var attack_type: Global.AttackType

var crit_chance: float
var crit_modifier: float = 1.0

func _ready() -> void:
	last_position = global_position
	if lifetime != -1.0:
		await get_tree().create_timer(lifetime).timeout
		queue_free()

func set_crit_chance(_crit_chance: float) -> void:
	crit_chance = _crit_chance

func set_crit_modifier(_crit_modifier: float) -> void:
	crit_modifier = _crit_modifier

func set_damage(_damage: float) -> void:
	damage += int(_damage)

func is_crit() -> bool:
	if crit_chance > randf():
		return true
	return false
