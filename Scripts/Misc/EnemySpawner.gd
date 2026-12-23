class_name EnemySpawner extends Node2D

@export var spawn_cooldown: int
@export var spawn_stray: float
@export var enemies: Array[PackedScene]
@export var enemy_placeholder: PackedScene
@export var spawn_positions: SpawnPositions

var is_spawn_cooldown: bool = false
var is_spawn_enabled: bool = false

var initial_wave: bool = true
var wave_score: int = BASE_WAVE_SCORE

var enemy_wave_placeholders: Array[EnemyPlaceholder]
var enemy_wave: Dictionary

signal enemy_spawned(enemy: Enemy)
signal wave_cleared

const BASE_WAVE_SCORE: int = 10
## elite chance on floor 1, grows each floor up to the max
@export var elite_base_chance: float = 0.04
@export var elite_chance_per_floor: float = 0.04
@export var elite_max_chance: float = 0.4
const WAVE_SCORE_PER_FLOOR: int = 15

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
	add_sibling(enemy)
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
		if enemy_wave.size() > 0:
			wave_cleared.emit()
		EnemyStore.enemies.clear()
		enemy_wave.clear()
		enemy_wave_placeholders.clear()
	
func wave_is_over() -> bool:
	if enemy_wave.size() == 0:
		return true
	return false

func create_enemy_wave() -> void:
	var current_wave_score = 0
	while current_wave_score < wave_score * SaveData.get_debt_wave_multiplier():
		var enemy: Enemy = enemies.pick_random().instantiate() as Enemy
		scale_enemy_for_floor(enemy)
		if randf() < get_elite_chance():
			make_elite(enemy, EliteAffix.random_affix())
		enemy_wave[enemy] = spawn_positions.get_random_spawn_position_centered()
		enemy.id = current_wave_score
		# guard against enemies with no score, which would loop forever
		current_wave_score += maxi(enemy.score, 1)
	wave_score += 20

func create_placeholders() -> void:
	for enemy in enemy_wave:
		var placeholder: EnemyPlaceholder = enemy_placeholder.instantiate() as EnemyPlaceholder
		placeholder.enemy = enemy
		placeholder.position = enemy_wave[enemy]
		placeholder.enemy_spawned.connect(_bubble_spawn_signal)
		enemy_wave_placeholders.append(placeholder)
		
func spawn_placeholders() -> void:
	for placeholder in enemy_wave_placeholders:
		add_sibling(placeholder)
		placeholder.global_position = placeholder.position
func get_elite_chance() -> float:
	return minf(elite_base_chance + elite_chance_per_floor * (RunState.current_floor - 1) + SaveData.get_debt_elite_bonus(), elite_max_chance)

func make_elite(enemy: Enemy, affix: EliteAffix.Affix) -> void:
	var elite := EliteAffix.new()
	elite.affix = affix
	elite.spawner = self
	enemy.add_child(elite)

## adds an enemy outside the wave system (e.g. splitter children)
func spawn_extra_enemy(enemy: Enemy, at: Vector2) -> void:
	add_sibling(enemy)
	enemy.global_position = at
	_bubble_spawn_signal(enemy)

## enemies on later floors have more health
func scale_enemy_for_floor(enemy: Enemy) -> void:
	for child in enemy.get_children():
		if child is HealthComponent:
			child.MAX_HEALTH = roundi(child.MAX_HEALTH * RunState.get_enemy_health_multiplier() * PlayerRegistry.get_enemy_health_scale())

## drops the current wave and waits for the next level to be ready
func reset_for_floor() -> void:
	is_spawn_enabled = false
	for enemy in enemy_wave:
		# enemies still waiting in a placeholder were never added to the tree
		if is_instance_valid(enemy) and !enemy.is_inside_tree():
			enemy.free()
	enemy_wave.clear()
	enemy_wave_placeholders.clear()
	initial_wave = true
	wave_score = BASE_WAVE_SCORE + WAVE_SCORE_PER_FLOOR * (RunState.current_floor - 1)
#endregion

func _on_spawn_positions_is_ready() -> void:
	is_spawn_enabled = true
	
func _bubble_spawn_signal(enemy: Enemy) -> void:
	EnemyStore.enemies[enemy] = enemy.global_position
	enemy_spawned.emit(enemy)
