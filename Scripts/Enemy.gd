class_name Enemy extends CharacterBody2D

@export var movement_speed: float
@export var smooth_factor: float
@export var base_damage: int
@export var base_health: int
@export var base_armor: int

@onready var target: Node2D = Global.player as Node2D

func _process(delta: float) -> void:
	if	(check_if_dead()):
		queue_free()

func check_if_dead() -> bool:
	return base_health > 0

func attack() -> void:
	pass

func take_damage(damage: int) -> void:
	base_health = base_health - (damage - base_armor)

func set_movement(delta: float) -> void:
	velocity = lerp(velocity, movement_speed * (target.global_position - global_position).normalized(), 4 * delta)

