class_name EnemySpawner extends Node2D

@export var spawn_cooldown: int
@export var spawn_stray: float
@export var enemies: Array[PackedScene]
@export var enemy_placeholder: PackedScene
@export var spawn_positions: SpawnPositions

var is_spawn_cooldown: bool = false
var is_spawn_enabled: bool = false

var initial_wave: bool = true
var wave_score: int = 100
var enemy_wave: Array[Enemy]
var enemy_wave_positions: Array[Vector2]
var enemy_wave_placeholders: Array[EnemyPlaceholder]

signal enemy_spawned(enemy: Enemy)

func _physics_process(_delta: float) -> void:
	if is_spawn_enabled:
		clean_wave()
		if initial_wave:
			spawn_wave()
			initial_wave = false
		if wave_is_over():
			spawn_wave()

func spawn_enemy(enemy_scene: PackedScene) -> void:
	is_spawn_cooldown = true
	var enemy = enemy_scene.instantiate() as Enemy
	get_parent().add_sibling(enemy)
	enemy.global_position = Vector2(spawn_positions.get_random_spawn_position_centered())
	enemy_spawned.emit(enemy)
	await get_tree().create_timer(spawn_cooldown, false).timeout
	is_spawn_cooldown = false
	
#region Wave Spawning

func spawn_wave() -> void:
	create_enemy_wave()
	create_placeholders()
	spawn_placeholders()

func clean_wave() -> void:
	var freed_objects: Array[bool]
	for enemy in enemy_wave:
		if !is_instance_valid(enemy):
			freed_objects.append(true)
	if freed_objects.size() == enemy_wave.size():
		enemy_wave.clear()
		enemy_wave_placeholders.clear()
		enemy_wave_positions.clear()
	
func wave_is_over() -> bool:
	if enemy_wave.size() == 0:
		return true
	return false

func spawn_enemy_after_placeholder(position: Vector2, enemy_index: int) -> void:
	var enemy: Enemy = enemy_wave[enemy_index]
	get_parent().add_sibling(enemy)
	enemy.global_position = enemy_wave_positions[enemy_index]
	enemy_spawned.emit(enemy)

func create_enemy_wave() -> void:
	var current_wave_score = 0
	while current_wave_score < wave_score:
		var enemy: Enemy = enemies.pick_random().instantiate() as Enemy
		enemy_wave.append(enemy)
		enemy_wave_positions.append(spawn_positions.get_random_spawn_position_centered())
		current_wave_score += enemy.score
	wave_score += 20

func create_placeholders() -> void:
	var index: int = 0
	for enemy in enemy_wave:
		var placeholder: EnemyPlaceholder = enemy_placeholder.instantiate() as EnemyPlaceholder
		placeholder.expired.connect(spawn_enemy_after_placeholder)
		placeholder.index = index
		placeholder.position = enemy_wave_positions[index]
		enemy_wave_placeholders.append(placeholder)
		index += 1

func spawn_placeholders() -> void:
	for placeholder in enemy_wave_placeholders:
		get_parent().add_sibling(placeholder)
		## TODO check if this is correct
		placeholder.global_position = placeholder.position
#endregion

func _on_spawn_positions_is_ready() -> void:
	is_spawn_enabled = true
