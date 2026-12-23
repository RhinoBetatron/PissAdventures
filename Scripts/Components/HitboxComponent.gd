class_name HitboxComponent extends Area2D

@export var health_component: HealthComponent
@export var collision_shape: CollisionShape2D
@export var i_frame_duration: float = 0.2
@export var has_i_frames: bool = false
@export var has_damage_numbers: bool = true

signal _on_take_damage
signal damaged(amount: int, is_critical: bool, attack: Attack)

signal kill

var invincible: bool = false
## set by things like dashing, independent of i-frames
var is_intangible: bool = false
var is_dead: bool = false

func _ready() -> void:
	# hurtboxes are only ever detected by attacks, they don't detect anything themselves
	if get_parent() is Player:
		collision_layer = CollisionLayers.PLAYER_HURTBOX
	elif get_parent() is Enemy:
		collision_layer = CollisionLayers.ENEMY_HURTBOX
	collision_mask = 0
	monitoring = false

func can_take_damage() -> bool:
	return !invincible and !is_intangible and !is_dead and health_component != null

## returns true if the attack actually dealt damage
func take_damage(attack: Attack) -> bool:
	if !can_take_damage() or !is_instance_valid(attack):
		return false
	var is_critical: bool = attack.is_crit()
	var amount: float = attack.damage * attack.damage_coefficient
	if is_critical:
		amount *= attack.crit_modifier
	health_component.damage(int(amount))
	if has_damage_numbers:
		DamageNumbers.display_damage_number(int(amount), global_position, is_critical)
	damaged.emit(int(amount), is_critical, attack)
	check_if_dead()
	if has_i_frames and !is_dead:
		set_invincible()
	return true

func set_invincible() -> void:
	invincible = true
	await get_tree().create_timer(i_frame_duration, false).timeout
	invincible = false

func check_if_dead() -> void:
	if health_component.health <= 0 and !is_dead:
		is_dead = true
		kill.emit()
	_on_take_damage.emit()
