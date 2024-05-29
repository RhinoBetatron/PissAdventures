class_name CactusAttack extends RangedAttack

var cactus_chance: float = 0.05
var cactus_damage: int = 50
var is_cactus: bool = false
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var last_position: Vector2
 
func _ready() -> void:
	pierce_count = 1
	super()
	attack_type = Global.AttackType.CACTUS_ATTACK
	last_position = global_position
	roll_for_cactus()
	if is_cactus:
		scale.x *= randf_range(1.0, 2.0)
		scale.y *= randf_range(1.0, 2.0)

func _physics_process(delta: float) -> void:
	super(delta)
	move_projectile(delta)
	sprite_direction = get_sprite_direction(last_position - global_position)
	apply_sprite_direction(sprite_direction)
	last_position = global_position

func roll_for_cactus() -> void:
	if cactus_chance > random.randf():
		sprite.frame = 1
		speed = 70
		damage = cactus_damage
		is_cactus = true

