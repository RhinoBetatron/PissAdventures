extends Node

## contains a dictionary thats mapped Enemy : Vector2 (Spawn position)
var enemies: Dictionary = {}

func get_nearest_enemy(enemy_from: Enemy) -> Enemy:
	var min_distance: Vector2 = Vector2.ZERO
	var is_first_iteration: bool = true
	var enemy_result: Enemy
	if is_instance_valid(enemy_from):
		for enemy_to: Enemy in enemies.duplicate():
			if is_instance_valid(enemy_to):
				var distance = enemy_to.global_position - enemy_from.global_position
				if is_first_iteration:
					min_distance = distance
					is_first_iteration = false
				elif distance < min_distance and enemy_to.id != enemy_from.id:
					min_distance = distance
					enemy_result = enemy_to
	return enemy_result
