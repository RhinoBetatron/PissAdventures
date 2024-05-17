class_name HitboxComponent extends Area2D

@export var health_component: HealthComponent
@export var collision_shape: CollisionShape2D
@export var i_frame_duration: float = 0.2
@export var has_i_frames: bool = false
@export var has_damage_numbers: bool = true

signal on_take_damage(attack: Attack)
signal _on_take_damage

signal kill

var invincible: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func take_damage(attack: Attack) -> void:
	if invincible:
		return
	if health_component:
		if is_crit(attack):
			var critical_damage: int = attack.damage * attack.crit_modifier as int
			health_component.damage(critical_damage)
			if has_damage_numbers:
				DamageNumbers.display_damage_number(critical_damage, global_position, true)
		else:
			health_component.damage(attack.damage as int)
			if has_damage_numbers:
				DamageNumbers.display_damage_number(attack.damage, global_position)
		
		check_if_dead(attack)
		if has_i_frames:
			set_invincible()
		
func set_invincible() -> void:
	invincible = true
	await get_tree().create_timer(i_frame_duration, false).timeout
	invincible = false

func is_crit(attack: Attack) -> bool:
	if attack.crit_chance > rng.randf():
		return true
	return false

func check_if_dead(attack: Attack) -> void:
	if health_component.health <= 0:
		kill.emit()
	_on_take_damage.emit()
