class_name FollowState extends State

@export var enemy: Enemy
@export var move_speed: float = 1.0
@export var deactivation_distance: float = 50.0

@onready var target: Node2D = Global.player as Node2D

func physics_update(delta: float):
	var direction = target.global_position - enemy.global_position
	if direction.length() > deactivation_distance:
		transitioned.emit(self, 'idle')
	else:
		enemy.velocity = direction.normalized() * (move_speed)
	
