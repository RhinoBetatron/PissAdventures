class_name FishAttackAoe extends AoeAttack

var rotation_speed: float = 0.6
var growth_factor: float = 1.02

func _process(delta: float) -> void:
	sprite.rotate(rotation_speed * delta)

func _physics_process(delta: float) -> void:
	area.scale += Vector2.ONE * growth_factor * delta
	sprite.scale += Vector2.ONE * growth_factor * delta
	sprite.self_modulate.a = sprite.self_modulate.a - (1 * delta / lifetime)
