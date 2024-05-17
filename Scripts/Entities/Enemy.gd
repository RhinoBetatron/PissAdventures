class_name Enemy extends CharacterBody2D

@export var sprite: Sprite2D
@export var experience: int

signal _die(experience: int)

func die():
	_die.emit(experience)	
	queue_free()
