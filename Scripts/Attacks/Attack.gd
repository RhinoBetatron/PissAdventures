class_name Attack extends Node2D

@export var sprite: Sprite2D
@export var area: Area2D
@export var speed: int
@export var damage: int
@export var damage_coefficient: float = 1.0
@export var lifetime: float

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.RIGHT

var crit_chance: float
var crit_modifier: float

func _ready() -> void:
	if lifetime != -1.0:
		await get_tree().create_timer(lifetime).timeout
		queue_free()

func _physics_process(_delta: float) -> void:
	var colliding_bodies = area.get_overlapping_bodies()
	for body in colliding_bodies:
		if body is TileMap:
			queue_free()

func inflict(attack: Attack) -> void:
	var colliding_areas = area.get_overlapping_areas()
	for colliding_area in colliding_areas:
		if colliding_area:
			if colliding_area is HitboxComponent:
				colliding_area.take_damage(attack)
				if attack is RangedAttack:
						queue_free()

func set_crit_chance(_crit_chance: float) -> void:
	crit_chance = _crit_chance

func set_crit_modifier(_crit_modifier: float) -> void:
	crit_modifier = _crit_modifier

func set_damage(_damage: float) -> void:
	damage += int(_damage)

func is_crit() -> bool:
	if crit_chance > randf():
		return true
	return false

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
