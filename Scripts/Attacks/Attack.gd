class_name Attack extends Node2D

@export var damage: int
@export var damage_coefficient: float = 1.0
@export var lifetime: float
@export var is_player_attack: bool = false
## impulse in px/s applied to enemies on hit
@export var knockback: float = 0.0

var last_position: Vector2
var attack_type: Global.AttackType

var crit_chance: float
var crit_explosion_ratio: float = 0.0
var price_tag_bonus: float = 0.0
## splash damage never triggers further splashes
var is_splash: bool = false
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

func get_knockback_direction(target_position: Vector2) -> Vector2:
	return global_position.direction_to(target_position)
