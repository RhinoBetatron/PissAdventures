class_name IdleState extends State

@export var enemy: Enemy
@export var move_speed: = 10
@export var follow_activation_distance: float = 100.0


var move_direction: Vector2
var wander_time: float

func randomize_wander():
	move_direction = Vector2(randf_range(-1,1), randf_range(-1, 1)).normalized()
	wander_time = randf_range(1,3)
	
func enter():
	enter_state.emit()
	randomize_wander()
	
func exit():
	enemy.velocity = Vector2.ZERO

func update(delta: float):
	if wander_time > 0:
		wander_time -= delta
	else:
		randomize_wander()

func physics_update(_delta: float):
	var target: Player = PlayerRegistry.get_nearest_player(enemy.global_position)
	if enemy:
		enemy.velocity = move_direction * move_speed
	if !is_instance_valid(target) or target == null: return
	var direction = target.global_position - enemy.global_position
	if	direction.length() < follow_activation_distance:
		transitioned.emit(self, 'follow')
