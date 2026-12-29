class_name EnemyPlaceholder extends Node2D

## Spawn warning: shows where an enemy is about to appear, then drops it in.

var lifetime: float = 3.0
var enemy: Enemy

signal enemy_spawned(enemy: Enemy)

func _ready() -> void:
	# a paused game (backpack, level-up) holds the spawn too
	await get_tree().create_timer(lifetime, false).timeout
	spawn_enemy()
	queue_free()

func spawn_enemy():
	add_sibling(enemy)
	enemy.global_position = global_position
	enemy_spawned.emit(enemy)

func _notification(what: int) -> void:
	# freed before spawning (e.g. leaving the floor): the enemy goes with it
	if what == NOTIFICATION_PREDELETE and is_instance_valid(enemy) and !enemy.is_inside_tree():
		enemy.free()
