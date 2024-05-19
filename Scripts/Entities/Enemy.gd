class_name Enemy extends CharacterBody2D

@export var sprite: Sprite2D
@export var experience: int

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.LEFT

signal _die(experience: int)

func die():
	_die.emit(experience)	
	queue_free()
