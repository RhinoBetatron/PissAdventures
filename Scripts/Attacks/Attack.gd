class_name Attack extends Node2D

@export var sprite: Sprite2D
@export var area: Area2D
@export var speed: int
@export var damage: int
@export var lifetime: float
@export var cooldown: float

var crit_chance: float
var crit_modifier: float
var is_on_cooldown: bool
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
@onready var stats: PlayerStats = Global.player_stats

func inflict(attack: Attack) -> void:
	var colliding_areas = area.get_overlapping_areas()
	for	 area in colliding_areas:
		if area is HitboxComponent:
			area.take_damage(attack)
			if attack is RangedAttack:
				queue_free()

func set_crit_chance(_crit_chance: float) -> void:
	crit_chance = _crit_chance

func set_crit_modifier(_crit_modifier: float) -> void:
	crit_modifier = _crit_modifier

func set_damage(_damage: float) -> void:
	damage += _damage

func is_crit() -> bool:
	if crit_chance > rng.randf():
		return true
	return false
