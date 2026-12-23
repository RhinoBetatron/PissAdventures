extends Node

## contains a dictionary thats mapped Enemy : Vector2 (Spawn position)
## only enemies that are actually spawned in the scene are registered
var enemies: Dictionary = {}

func reset() -> void:
	enemies = {}

func enemy_exists(_enemy: Enemy) -> bool:
	return enemies.has(_enemy)

func get_nearest_enemy(position: Vector2, exclude: Array = []) -> Enemy:
	var min_distance_sq: float = INF
	var result: Enemy = null
	for enemy in enemies:
		if !is_instance_valid(enemy) or exclude.has(enemy): continue
		var distance_sq: float = position.distance_squared_to(enemy.global_position)
		if distance_sq < min_distance_sq:
			min_distance_sq = distance_sq
			result = enemy
	return result

func get_nearest_enemy_position(position: Vector2) -> Vector2:
	var nearest: Enemy = get_nearest_enemy(position)
	if nearest == null:
		return Vector2.ZERO
	return nearest.global_position

## returns INF if there are no enemies
func get_nearest_enemy_distance(position: Vector2) -> float:
	var nearest: Enemy = get_nearest_enemy(position)
	if nearest == null:
		return INF
	return position.distance_to(nearest.global_position)
