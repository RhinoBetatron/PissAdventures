class_name RangedAttack extends Attack

@export var is_ricochet: bool = false
@export var pierce_count: int = 0
@export var speed: int

var projectile_count: int = 1

func _ready() -> void:
	super()
	area.area_entered.connect(inflict)
	if is_ricochet:
		pierce_count += 1

func inflict(area: Area2D) -> void:
	if area is HitboxComponent:
		area.take_damage(self)
		if is_ricochet:
			var distance = EnemyStore.get_nearest_enemy_position(global_position) - global_position
			global_rotation = distance.angle()
		if pierce_count <= 0:
			queue_free()
		if pierce_count > 0:
			pierce_count -= 1
	
func move_projectile(delta: float) -> void:
	global_position += Vector2.RIGHT.rotated(global_rotation) * speed * delta

func set_pierce(_pierce_count: int) -> void:
	pierce_count += _pierce_count

func set_ricochet(_is_ricochet: bool) -> void:
	is_ricochet = _is_ricochet
