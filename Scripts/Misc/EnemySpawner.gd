class_name EnemySpawner extends Node2D

@export var spawn_cooldown: int
@export var spawn_stray: float
@export var enemies: Array[PackedScene]
@export var spawn_positions: SpawnPositions

var is_spawn_cooldown: bool = false
var is_spawn_enabled: bool = false

signal enemy_spawned(enemy: Enemy)

func _physics_process(_delta: float) -> void:
	if !is_spawn_cooldown and is_spawn_enabled:
		spawn_enemy(enemies.pick_random())

func spawn_enemy(enemy_scene: PackedScene) -> void:
	is_spawn_cooldown = true
	var enemy = enemy_scene.instantiate() as Enemy
	get_parent().add_sibling(enemy)
	enemy.global_position = Vector2(spawn_positions.get_random_spawn_position_centered())
	##enemy.global_position = Vector2(spawn_positions.get_random_spawn_position() * 8) + Vector2(8, 4)
	enemy_spawned.emit(enemy)
	await get_tree().create_timer(spawn_cooldown, false).timeout
	is_spawn_cooldown = false

func _on_spawn_positions_is_ready() -> void:
	is_spawn_enabled = true
