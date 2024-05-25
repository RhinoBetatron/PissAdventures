class_name EnemyAttack extends State

@export var enemy: Enemy
@export var attack_activation_distance: float = 80.0
@export var attack_interval: float = 3.0
@export var move_speed: float = 50.0
var attack_on_cooldown: bool = false

@onready var target: Node2D = Global.player as Node2D

signal attack

func enter() -> void:
	enter_state.emit()

func physics_update(delta: float):
	var direction = target.global_position - enemy.global_position
	if direction.length() > attack_activation_distance:
		enemy.velocity = direction.normalized() * (move_speed)
	else:
		attack.emit()
	
