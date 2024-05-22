class_name PlayerAttackManager extends Node2D

@export var player: Player

var is_attacking: bool = false
var is_on_cooldown: bool = false

func spawn_attack() -> void:
	is_on_cooldown = true
	player.attack()
	await get_tree().create_timer(player.stats.base_attack_duration, false).timeout
	is_on_cooldown = false

func _input(event: InputEvent) -> void:
	if	event.is_action_pressed("piss"):
		is_attacking = true
	if	event.is_action_released("piss"):
		is_attacking = false
	
func _process(_delta: float) -> void:
	if	(is_attacking and !is_on_cooldown):
		spawn_attack()
	pass

