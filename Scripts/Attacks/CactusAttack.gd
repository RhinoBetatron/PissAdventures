class_name CactusAttack extends ProjectileAttack

var cactus_chance: float = 0.05
var cactus_damage: int = 50
var is_cactus: bool = false
var random: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	super()
	attack_type = Global.AttackType.CACTUS_ATTACK
	roll_for_cactus()
	if is_cactus:
		scale.x *= randf_range(1.0, 2.0)
		scale.y *= randf_range(1.0, 2.0)

func roll_for_cactus() -> void:
	if cactus_chance > random.randf():
		sprite.frame = 1
		speed = 70
		set_direction(directional_speed)
		damage = cactus_damage
		is_cactus = true

