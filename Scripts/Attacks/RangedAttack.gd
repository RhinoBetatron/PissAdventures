class_name RangedAttack extends Attack

@export var sprite: Sprite2D
@export var is_ricochet: bool = false
@export var ricochet_count: int = 0

@export var pierce_count: int = 0

@export var is_homing: bool = false
@export var homing_force: float = 200.0
@export var homing_distance: float = 60.0

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.RIGHT

func _init() -> void:
	# ranged attacks push enemies by default, scenes can still override this
	knockback = 40.0

func update_pierce_count(_pierce_count: int) -> void:
	pierce_count += _pierce_count

func set_is_ricochet() -> void:
	is_ricochet = true

func update_ricochet_count(modifier: float):
	if modifier == 0:
		return
	is_ricochet = true
	ricochet_count += roundi(modifier)

func update_homing(modifier: float):
	if modifier == 0:
		return
	if is_homing:
		homing_distance += modifier
	else:
		is_homing = true
		homing_distance += modifier

func get_sprite_direction(direction: Vector2) -> int:
	if direction.x > 0 and abs(direction.x) > abs(direction.y):
		return SpriteDirection.LEFT
	if direction.x < 0 and abs(direction.x) > abs(direction.y):
		return SpriteDirection.RIGHT
	if direction.y < 0 and abs(direction.y) > abs(direction.x):
		return SpriteDirection.DOWN
	if direction.y > 0 and abs(direction.y) > abs(direction.x):
		return SpriteDirection.UP
	return SpriteDirection.LEFT

func apply_sprite_direction(direction: int) -> void:
	if direction == SpriteDirection.RIGHT:
		sprite.flip_h = false
		sprite.flip_v = false
	if direction == SpriteDirection.LEFT:
		sprite.flip_h = false
		sprite.flip_v = true
	if direction == SpriteDirection.UP:
		sprite.flip_h = false
		sprite.flip_v = false
	if direction == SpriteDirection.DOWN:
		sprite.flip_h = false
		sprite.flip_v = true
