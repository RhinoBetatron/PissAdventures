class_name HealthComponent extends Node2D

@export var MAX_HEALTH: = 10
@export var health_bar: ProgressBar

var health: float

func _ready() -> void:
	health = MAX_HEALTH
	if is_instance_valid(health_bar):
		if health_bar is HealthBar || health_bar is PlayerHealthBar:
			health_bar.init_health(health)

func damage(amount: float):
	health = health - amount
	if is_instance_valid(health_bar):
		if health_bar is HealthBar || health_bar is PlayerHealthBar:
			health_bar._set_health(health)

func heal(amount: float) -> void:
	health = minf(health + amount, MAX_HEALTH)
	if is_instance_valid(health_bar):
		if health_bar is HealthBar || health_bar is PlayerHealthBar:
			health_bar._set_health(health)
