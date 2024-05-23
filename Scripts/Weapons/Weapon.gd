class_name Weapon extends Node2D

@export var attack_scene: PackedScene
@export var sprite: Sprite2D
@export var attack_position: Node2D
@export var animation_player: AnimationPlayer

@export var attack_duration_multiplier: float = 1.0

signal cooldown(value: bool)

func _ready() -> void:
	global_position = get_parent().global_position

func _process(delta: float) -> void:
	look_at(get_global_mouse_position())
	flip_weapon()

func flip_weapon() -> void:
	if global_position.x > get_global_mouse_position().x:
		sprite.flip_v = true
	else:
		sprite.flip_v = false

func spawn_attack(stats: PlayerStats) -> void:
	animate_attack()
	cooldown.emit(true)
	var mouse_position = get_global_mouse_position()
	var attack_starting_point = Vector2(attack_position.global_position.x, attack_position.global_position.y)
	var exit_angle = (mouse_position - attack_starting_point).angle()
	for i in stats.projectile_count:
		var instantiated_attack: Attack = attack_scene.instantiate() as Attack
		instantiated_attack.rotation = exit_angle
		instantiated_attack.rotation += stats.projectile_spread * i
		instantiated_attack.rotation -= (stats.projectile_spread * (stats.projectile_count - 1)) / 2
		get_parent().get_parent().add_sibling(instantiated_attack)
		instantiated_attack.global_position = attack_starting_point
		instantiated_attack.set_damage(stats.attack_damage)
		instantiated_attack.set_crit_chance(stats.crit_chance)
		instantiated_attack.set_crit_modifier(stats.crit_modifier)
	await get_tree().create_timer(stats.base_attack_duration *  (1 / attack_duration_multiplier), false).timeout
	cooldown.emit(false)

func animate_attack() -> void:
	if animation_player.is_playing():
		animation_player.stop()
		animation_player.play("attack")
	animation_player.play("attack")
