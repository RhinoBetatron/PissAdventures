extends Node

## contains a dictionary thats mapped Enemy : Vector2 (Spawn position)
var enemies: Dictionary = {}

func reset() -> void:
	enemies = {}

func enemy_exists(_enemy: Enemy) -> bool:
	for enemy: Enemy in enemies:
		return _enemy == enemy 
	return false

func get_nearest_enemy(position: Vector2) -> Enemy:
	var min: float = 0
	var is_first_iteration: bool = true
	var result: Enemy
	for enemy: Enemy in enemies:
		if is_first_iteration:
			min = position.distance_squared_to(enemy.global_position)
			is_first_iteration = false
		if position.distance_squared_to(enemy.global_position) < min:
			min = position.distance_squared_to(enemy.global_position)
			result = enemy
	return result

func get_nearest_enemy_position(position: Vector2) -> Vector2:
	var min: float = 0
	var is_first_iteration: bool = true
	var result: Vector2
	for enemy: Enemy in enemies:
		if is_first_iteration:
			min = position.distance_squared_to(enemy.global_position)
			is_first_iteration = false
		if position.distance_squared_to(enemy.global_position) < min:
			min = position.distance_squared_to(enemy.global_position)
			result = enemy.global_position
	return result

func get_nearest_enemy_distance(position: Vector2) -> float:
	var min: float = 0
	var is_first_iteration: bool = true
	var enemy_position: Vector2
	for enemy: Enemy in enemies:
		if is_first_iteration:
			min = position.distance_squared_to(enemy.global_position)
			is_first_iteration = false
		if position.distance_squared_to(enemy.global_position) < min:
			min = position.distance_squared_to(enemy.global_position)
			enemy_position = enemy.global_position
	var distance_to_nearest_enemy = Vector2(enemy_position - position).length()
	return distance_to_nearest_enemy
