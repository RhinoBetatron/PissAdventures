class_name PlayerStats extends Node

## Stats that belong to the player rather than a weapon. Every player has
## their own, worked out from their character and backpack.

@export var base_move_speed: float = 41.67
## distance at which pickups start flying to you
@export var base_pickup_radius: float = 40.0

var move_speed: float
var pickup_radius: float
## max health on top of the base, from items, the character and the Pawn Shop
var bonus_max_health: int = 0

func _ready() -> void:
	apply(StatSum.new())

func apply(mods: StatSum) -> void:
	var S := StatModifier.Stat
	move_speed = mods.apply(S.MOVE_SPEED, base_move_speed)
	pickup_radius = mods.apply(S.PICKUP_RADIUS, base_pickup_radius) * SaveData.get_pickup_radius_multiplier()
	bonus_max_health = roundi(mods.apply(S.MAX_HEALTH, 0.0)) + SaveData.get_bonus_max_health()
