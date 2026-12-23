class_name FollowState extends State

@export var enemy: Enemy
@export var move_speed: float = 1.0
@export var deactivation_distance: float = 120.0
@export var has_attack_state: bool = false
@export var attack_activation_distance: float = 80.0


func enter() -> void:
	enter_state.emit()

func physics_update(_delta: float):
	var target: Player = PlayerRegistry.get_nearest_player(enemy.global_position)
	if !is_instance_valid(target) or target == null: return
	var direction = target.global_position - enemy.global_position
	enemy.velocity = direction.normalized() * (move_speed)
	if direction.length() > deactivation_distance:
		transitioned.emit(self, 'idle')
	if has_attack_state:
		if direction.length() < attack_activation_distance:
			transitioned.emit(self, 'attack')

func exit() -> void:
	enemy.velocity = Vector2.ZERO
