class_name EnemyPlaceholder extends Node2D

var lifetime: float = 3.0
var enemy: Enemy

signal enemy_spawned(enemy: Enemy)

func _ready() -> void:
	await get_tree().create_timer(lifetime).timeout
	spawn_enemy()
	queue_free()

func spawn_enemy():
	add_sibling(enemy)
	enemy.global_position = global_position
	enemy_spawned.emit(enemy)
