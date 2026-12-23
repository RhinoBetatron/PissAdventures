class_name EnemyAttack extends State

@export var enemy: Enemy
@export var attack_activation_distance: float = 80.0
@export var attack_interval: float = 3.0
@export var move_speed: float = 20.0
var attack_on_cooldown: bool = false


signal attack

func enter() -> void:
	enter_state.emit()

func physics_update(_delta: float):
	var target: Player = PlayerRegistry.get_nearest_player(enemy.global_position)
	if !is_instance_valid(target) or target == null: return
	var direction = target.global_position - enemy.global_position
	if direction.length() > attack_activation_distance:
		transitioned.emit(self, 'follow')
	else:
		attack.emit()
