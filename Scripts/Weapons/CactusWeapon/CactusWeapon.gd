class_name CactusWeapon extends Weapon

var attack_speed_multiplier: float = 1.1
var base_attack_speed: float
var target_attack_speed: float = 20.0
	

func _ready() -> void:
	base_attack_speed = attack_speed
	super()

func _process(delta: float) -> void:
	if is_attacking:
		attack_speed = lerp(attack_speed, target_attack_speed, 0.05 * delta)
		animation_player.speed_scale = lerp(animation_player.speed_scale, 4.0, 0.5 * delta)
	else:
		attack_speed = base_attack_speed
		animation_player.speed_scale = lerp(animation_player.speed_scale, 1.0, 4.0 * delta)
	super(delta)
	

