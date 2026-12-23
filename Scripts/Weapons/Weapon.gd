class_name Weapon extends Node2D

@export var attack_scene: PackedScene
@export var sprite: Sprite2D
@export var attack_position: Node2D
@export var animation_player: AnimationPlayer
@export var is_continuous_animation: bool = false

@export var attack_speed: float = 1.0
var is_attacking: bool
var level: int = 1
const MAX_LEVEL: int = 5
## each level above 1 adds this much damage
const DAMAGE_PER_LEVEL: float = 0.25
var shots_fired: int = 0
## small angle offset of the free Buy One Get One volley
const BOGO_SPREAD: float = 0.08
## the player holding this weapon
var holder: Player

signal cooldown(value: bool)

func _ready() -> void:
	global_position = get_parent().global_position
	holder = find_holder()

func find_holder() -> Player:
	var node: Node = get_parent()
	while node != null and !(node is Player):
		node = node.get_parent()
	return node as Player

func get_aim_position() -> Vector2:
	if holder != null:
		return holder.get_aim_position()
	return get_global_mouse_position()

func _process(_delta: float) -> void:
	is_attacking = holder != null and holder.is_attacking
	look_at(get_aim_position())
	flip_weapon()
	if is_continuous_animation:
		if is_attacking:
			animation_player.play("attack")
		else:
			animation_player.stop()

func flip_weapon() -> void:
	if global_position.x > get_aim_position().x:
		sprite.scale.y = -1.0
	else:
		sprite.scale.y = 1.0

func spawn_attack(stats: PlayerStats) -> void:
	if !is_continuous_animation:
		animate_attack()
	cooldown.emit(true)
	var aim_position: Vector2 = get_aim_position()
	var attack_starting_point = Vector2(attack_position.global_position.x, attack_position.global_position.y)
	var exit_angle = (aim_position - attack_starting_point).angle()
	shots_fired += 1
	fire_volley(stats, attack_starting_point, exit_angle)
	var bogo_interval: int = stats.get_bogo_interval()
	if bogo_interval > 0 and shots_fired % bogo_interval == 0:
		fire_volley(stats, attack_starting_point, exit_angle + randf_range(-BOGO_SPREAD, BOGO_SPREAD))
	await get_tree().create_timer(maxf(stats.attack_duration, 0.1) * (1 / attack_speed), false).timeout
	cooldown.emit(false)

func fire_volley(stats: PlayerStats, attack_starting_point: Vector2, exit_angle: float) -> void:
	for i in stats.projectile_count:
		var instantiated_attack: Attack = attack_scene.instantiate() as Attack
		instantiated_attack.rotation = exit_angle
		instantiated_attack.rotation += stats.projectile_spread * i
		instantiated_attack.rotation -= (stats.projectile_spread * (stats.projectile_count - 1)) / 2
		instantiated_attack.global_position = attack_starting_point
		instantiated_attack.set_damage(stats.attack_damage)
		instantiated_attack.set_crit_chance(stats.crit_chance)
		instantiated_attack.set_crit_modifier(stats.crit_modifier)
		instantiated_attack.damage_coefficient *= 1.0 + DAMAGE_PER_LEVEL * (level - 1)
		instantiated_attack.crit_explosion_ratio = stats.crit_explosion_ratio
		instantiated_attack.price_tag_bonus = stats.price_tag_bonus
		if instantiated_attack is ProjectileAttack:
			instantiated_attack.wall_split_count = stats.wall_split_count
		if instantiated_attack is RangedAttack:
			if stats.has_ricochet:
				instantiated_attack.set_is_ricochet()
			instantiated_attack.update_ricochet_count(stats.ricochet_count)
			instantiated_attack.update_pierce_count(stats.pierce_count)
			instantiated_attack.update_homing(stats.homing_distance)
		get_parent().get_parent().add_sibling(instantiated_attack)

## returns false if already at max level
func level_up() -> bool:
	if level >= MAX_LEVEL: return false
	level += 1
	return true

func animate_attack() -> void:
	if animation_player.is_playing():
		animation_player.stop()
		animation_player.play("attack")
	animation_player.play("attack")
