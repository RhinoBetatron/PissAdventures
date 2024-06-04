class_name Weapon extends Node2D

@export var attack_scene: PackedScene
@export var sprite: Sprite2D
@export var attack_position: Node2D
@export var animation_player: AnimationPlayer
@export var is_continuous_animation: bool = false

@export var attack_speed: float = 1.0
var is_attacking: bool

var ray_data: Dictionary

signal cooldown(value: bool)

func _ready() -> void:
	global_position = get_parent().global_position

func _process(_delta: float) -> void:
	look_at(get_global_mouse_position())
	flip_weapon()
	if is_continuous_animation:
		if is_attacking:
			animation_player.play("attack")
		else:
			animation_player.stop()

func _physics_process(delta: float) -> void:
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, get_global_mouse_position())
	ray_data = space_state.intersect_ray(query)
	print(ray_data)

func flip_weapon() -> void:
	if global_position.x > get_global_mouse_position().x:
		sprite.flip_v = true
	else:
		sprite.flip_v = false

func spawn_attack(stats: PlayerStats) -> void:
	if !is_continuous_animation:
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
		instantiated_attack.global_position = attack_starting_point
		instantiated_attack.set_damage(stats.attack_damage)
		instantiated_attack.set_crit_chance(stats.crit_chance)
		instantiated_attack.set_crit_modifier(stats.crit_modifier)
		if instantiated_attack is RangedAttack:
			instantiated_attack.set_ricochet(stats.has_ricochet)
			instantiated_attack.set_pierce(stats.pierce_count)
			instantiated_attack.ray_data = ray_data
		get_parent().get_parent().add_sibling(instantiated_attack)
	await get_tree().create_timer(stats.base_attack_duration *  (1 / attack_speed), false).timeout
	cooldown.emit(false)

func _input(event: InputEvent) -> void:
	if	event.is_action_pressed("attack"):
		is_attacking = true
	if	event.is_action_released("attack"):
		is_attacking = false

func animate_attack() -> void:
	if animation_player.is_playing():
		animation_player.stop()
		animation_player.play("attack")
	animation_player.play("attack")
