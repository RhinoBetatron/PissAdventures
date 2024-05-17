class_name Spawner extends Node2D

@export var spawn_cooldown: int
@export var spawn_stray: float
@export var enemies: Array[PackedScene]

var rng = RandomNumberGenerator.new()
var is_spawn_cooldown: bool = false

signal enemy_spawned(enemy: Enemy)

func _physics_process(_delta: float) -> void:
	if !is_spawn_cooldown:
		spawn_enemy(enemies.pick_random())

func spawn_enemy(enemy_scene: PackedScene) -> void:
	is_spawn_cooldown = true
	var enemy = enemy_scene.instantiate() as Enemy
	get_parent().add_sibling(enemy)
	enemy.global_position = Global.player.global_position - get_spawn_position()
	enemy_spawned.emit(enemy)
	await get_tree().create_timer(spawn_cooldown, false).timeout
	is_spawn_cooldown = false

func get_spawn_position() -> Vector2:
	var stray_x : float = rng.randf_range(-spawn_stray, spawn_stray)
	var stray_y : float = rng.randf_range(-spawn_stray, spawn_stray)
	return Vector2(stray_x, stray_y)
