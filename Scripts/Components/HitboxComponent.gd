class_name HitboxComponent extends Area2D

@export var health_component: HealthComponent
@export var collision_shape: CollisionShape2D
@export var i_frame_duration: float = 0.2
@export var has_i_frames: bool = false

signal on_take_damage(damage: int)
signal _on_take_damage

signal kill

var invincible: bool = false
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

func take_damage(attack: Attack) -> void:
	if invincible:
		return
	if health_component:
		if is_crit(attack):
			var critical_damage = attack.damage * attack.crit_modifier
			health_component.damage(critical_damage)
			check_if_dead(critical_damage)
		else:
			health_component.damage(attack.damage)
			check_if_dead(attack.damage)
		if has_i_frames:
			set_invincible()
		
func set_invincible() -> void:
	invincible = true
	await get_tree().create_timer(i_frame_duration, false).timeout
	invincible = false

func is_crit(attack: Attack) -> bool:
	if attack.crit_chance > rng.randf():
		print('crit')
		return true
	return false

func check_if_dead(damage: int) -> void:
	if health_component.health <= 0:
		kill.emit()
	else: 
		on_take_damage.emit(damage)
		_on_take_damage.emit()
