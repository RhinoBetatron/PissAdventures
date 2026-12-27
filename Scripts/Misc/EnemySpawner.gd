class_name EnemySpawner extends Node2D

## Builds waves of enemies for the RoomDirector: picks enemies up to a score
## budget, toughens them for the floor, rolls elites and drops them into a
## room behind a short spawn warning.

@export var spawn_stray: float
@export var enemies: Array[PackedScene]
@export var enemy_placeholder: PackedScene
@export var spawn_positions: SpawnPositions

## how long the warning marker shows before an enemy appears
@export var spawn_warning_time: float = 1.2
## enemies never appear closer than this to a player
@export var min_spawn_distance: float = 48.0

signal enemy_spawned(enemy: Enemy)

## elite chance on floor 1, grows each floor up to the max
@export var elite_base_chance: float = 0.04
@export var elite_chance_per_floor: float = 0.04
@export var elite_max_chance: float = 0.4

## spawns enemies worth `budget` score inside `room`, `elites` of them
## guaranteed elite. Returns them so the caller can tell when they're dead.
func spawn_room_wave(room: FloorPlan.Room, budget: int, elites: int = 0) -> Array[Enemy]:
	var wave: Array[Enemy] = []
	var score: int = 0
	var avoid: Array = PlayerRegistry.get_living_players().map(func(p: Player): return p.global_position)
	while score < budget * SaveData.get_debt_wave_multiplier() or wave.size() < elites:
		var enemy: Enemy = enemies.pick_random().instantiate() as Enemy
		scale_enemy_for_floor(enemy)
		if wave.size() < elites or randf() < get_elite_chance():
			make_elite(enemy, EliteAffix.random_affix())
		enemy.id = score
		# guard against enemies with no score, which would loop forever
		score += maxi(enemy.score, 1)
		wave.append(enemy)
		spawn_with_warning(enemy, spawn_positions.get_random_position_in_room(room, avoid, min_spawn_distance))
	return wave

func spawn_with_warning(enemy: Enemy, at: Vector2) -> void:
	var placeholder: EnemyPlaceholder = enemy_placeholder.instantiate() as EnemyPlaceholder
	placeholder.enemy = enemy
	placeholder.lifetime = spawn_warning_time
	placeholder.enemy_spawned.connect(_bubble_spawn_signal)
	add_sibling(placeholder)
	placeholder.global_position = at

func get_elite_chance() -> float:
	return minf(elite_base_chance + elite_chance_per_floor * (RunState.current_floor - 1) + SaveData.get_debt_elite_bonus(), elite_max_chance)

func make_elite(enemy: Enemy, affix: EliteAffix.Affix) -> void:
	var elite := EliteAffix.new()
	elite.affix = affix
	elite.spawner = self
	enemy.add_child(elite)

## adds an enemy outside of a wave (e.g. splitter children, boss summons)
func spawn_extra_enemy(enemy: Enemy, at: Vector2) -> void:
	add_sibling(enemy)
	enemy.global_position = at
	_bubble_spawn_signal(enemy)

## enemies on later floors have more health
func scale_enemy_for_floor(enemy: Enemy) -> void:
	for child in enemy.get_children():
		if child is HealthComponent:
			child.MAX_HEALTH = roundi(child.MAX_HEALTH * RunState.get_enemy_health_multiplier() * PlayerRegistry.get_enemy_health_scale())

func _bubble_spawn_signal(enemy: Enemy) -> void:
	EnemyStore.enemies[enemy] = enemy.global_position
	enemy_spawned.emit(enemy)
