class_name Enemy extends CharacterBody2D

@export var sprite: Sprite2D
@export var experience: int
@export var score: int
var is_last_enemy_in_wave: bool

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.LEFT

signal _die(experience: int)
signal die_no_args()

func die():
	_die.emit(experience)
	die_no_args.emit()	
	queue_free()
