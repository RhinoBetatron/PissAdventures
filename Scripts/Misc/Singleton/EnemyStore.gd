extends Node

## contains a dictionary thats mapped Enemy : Vector2 (Spawn position)
var enemies: Dictionary = {}

func get_nearest_enemy_position(position: Vector2) -> Vector2:
	var min: float = 0
	var is_first_iteration: bool = true
	var result: Vector2
	for enemy: Node2D in enemies:
		if is_first_iteration:
			min = position.distance_squared_to(enemy.global_position)
			is_first_iteration = false
		if position.distance_squared_to(enemy.global_position) < min:
			min = position.distance_squared_to(enemy.global_position)
			result = enemy.global_position
	return result
