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

func take_damage(attack: Attack) -> void:
	if invincible:
		return
	if health_component:
		if attack.is_crit():
			var critical_damage: int = int((attack.damage * attack.damage_coefficient) * attack.crit_modifier)
			health_component.damage(critical_damage)
			if has_damage_numbers:
				DamageNumbers.display_damage_number(critical_damage, global_position, true)
		else:
			health_component.damage(int(attack.damage * attack.damage_coefficient))
			if has_damage_numbers:
				DamageNumbers.display_damage_number(int(attack.damage * attack.damage_coefficient), global_position)
		check_if_dead(attack)
		if has_i_frames:
			set_invincible()
		
func set_invincible() -> void:
	invincible = true
	await get_tree().create_timer(i_frame_duration, false).timeout
	invincible = false

func check_if_dead(attack: Attack) -> void:
	if health_component.health <= 0:
		kill.emit()
	_on_take_damage.emit()
