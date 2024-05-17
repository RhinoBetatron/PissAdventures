class_name PlayerAttackManager extends Node2D

const basic_attack: PackedScene = preload("res://Scenes/Attacks/ninja_star_attack.tscn")
@export var player: Player
@export var stats: PlayerStats

var is_attacking: bool = false
var is_on_cooldown: bool = false

func perform_attack() -> void:
	spawn_basic_attack()
	
func spawn_basic_attack() -> void:
	is_on_cooldown = true
	var mouse_position = get_global_mouse_position()
	var attack_starting_point = Vector2(player.global_position.x, player.global_position.y - 8)
	var exit_angle = (mouse_position - attack_starting_point).angle()
	var attack : NinjaStarAttack = basic_attack.instantiate() as NinjaStarAttack
	attack.rotation = exit_angle
	get_parent().add_sibling(attack)
	attack.global_position = attack_starting_point
	attack.set_crit_chance(stats.crit_chance)
	print(stats.crit_chance)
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
