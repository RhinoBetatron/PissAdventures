class_name PlayerAttackManager extends Node2D

const basic_attack: PackedScene = preload("res://Scenes/Attacks/ninja_star_attack.tscn")
@export var player: Player
@export var stats: PlayerStats

var is_attacking: bool = false
var is_on_cooldown: bool = false

var spread_angle: float = 0.2

func perform_attack() -> void:
	spawn_basic_attack()
	
func spawn_basic_attack() -> void:
	is_on_cooldown = true
	var mouse_position = get_global_mouse_position()
	var attack_starting_point = Vector2(player.global_position.x, player.global_position.y - 8)
	var exit_angle = (mouse_position - attack_starting_point).angle()
	handle_attack_attributes(basic_attack, attack_starting_point, exit_angle)
	await get_tree().create_timer(player.stats.base_attack_duration, false).timeout
	is_on_cooldown = false

func handle_attack_attributes(attack: PackedScene, attack_starting_point: Vector2, exit_angle: float) -> void:
	for i in stats.projectile_count:
		var instantiated_attack: NinjaStarAttack = attack.instantiate() as NinjaStarAttack
		instantiated_attack.rotation = exit_angle
		instantiated_attack.rotation += spread_angle * i
		instantiated_attack.rotation -= (spread_angle * (stats.projectile_count - 1)) / 2
		get_parent().add_sibling(instantiated_attack)
		instantiated_attack.global_position = attack_starting_point
		instantiated_attack.set_damage(stats.attack_damage)
		instantiated_attack.set_crit_chance(stats.crit_chance)
		instantiated_attack.set_crit_modifier(stats.crit_modifier)
		

func _input(event: InputEvent) -> void:
	if	event.is_action_pressed("piss"):
		is_attacking = true
	if	event.is_action_released("piss"):
		is_attacking = false
	
func _process(_delta: float) -> void:
	if	(is_attacking and !is_on_cooldown):
		spawn_basic_attack()
	pass

