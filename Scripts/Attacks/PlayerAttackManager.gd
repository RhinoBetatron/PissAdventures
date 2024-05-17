class_name PlayerAttackManager extends Node2D

const basic_attack: PackedScene = preload("res://Scenes/Attacks/ninja_star_attack.tscn")

@export var player: Player

var is_attacking: bool = false
var is_on_cooldown: bool = false

func spawn_basic_attack() -> void:
	is_on_cooldown = true
	var mouse_position = get_global_mouse_position()
	var exit_angle = (mouse_position - global_position).angle()
	var basic_projectile : NinjaStarAttack = basic_attack.instantiate() as NinjaStarAttack
	basic_projectile.rotation = exit_angle
	get_parent().add_sibling(basic_projectile)
	basic_projectile.global_position = global_position
	await get_tree().create_timer(player.stats.base_attack_duration, false).timeout
	is_on_cooldown = false

func _input(event: InputEvent) -> void:
	if	event.is_action_pressed("piss"):
		is_attacking = true
	if	event.is_action_released("piss"):
		is_attacking = false
	
func _process(_delta: float) -> void:
	if	(is_attacking and !is_on_cooldown):
		spawn_basic_attack()
	pass
