class_name FloorManager extends Node

## Opens a portal once enough waves are cleared and moves the run to the next floor.
## Waves keep coming while the portal is open, so lingering is a risk/reward choice.

@export var enemy_spawner: EnemySpawner
@export var level_generator: LevelGenerator
@export var spawn_positions: SpawnPositions
@export var waves_per_floor: int = 3
@export var floors_per_act: int = 3
## items lying around on every floor, waiting to be found
@export var items_per_floor: int = 2

var waves_cleared: int = 0
var portal: Portal

signal portal_opened(portal: Portal)
signal floor_started(current_floor: int)

func _ready() -> void:
	enemy_spawner.wave_cleared.connect(_on_wave_cleared)

## one extra wave every second floor
func get_waves_needed() -> int:
	return waves_per_floor + (RunState.current_floor - 1) / 2

func _on_wave_cleared() -> void:
	waves_cleared += 1
	if waves_cleared >= get_waves_needed() and portal == null:
		open_portal()

func open_portal() -> void:
	portal = Portal.new()
	portal.entered.connect(next_floor, CONNECT_DEFERRED)
	get_parent().add_child(portal)
	portal.global_position = spawn_positions.get_random_spawn_position_centered()
	DamageNumbers.display_text("PORTAL OPEN", portal.global_position + Vector2(0, -14), Color("#c9f"))
	portal_opened.emit(portal)

func next_floor() -> void:
	collect_leftover_pickups()
	clear_floor()
	RunState.advance_floor()
	waves_cleared = 0
	enemy_spawner.reset_for_floor()
	# alternate the tileset every act
	@warning_ignore("integer_division")
	var act: int = (RunState.current_floor - 1) / floors_per_act
	level_generator.tileset = LevelGenerator.Tileset.STONE if act % 2 == 0 else LevelGenerator.Tileset.WOOD
	level_generator.generate_level()
	floor_started.emit(RunState.current_floor)

## scatters a few items over the freshly generated floor
func _on_spawn_positions_is_ready() -> void:
	for i in items_per_floor:
		var pickup := ItemPickup.create(Catalog.roll_found())
		get_parent().add_child.call_deferred(pickup)
		pickup.position = spawn_positions.get_random_spawn_position_centered()

## anything you didn't pick up is collected on the way out
func collect_leftover_pickups() -> void:
	for node in get_parent().get_children():
		if node is Pickup:
			node.collect()
		elif node is ItemPickup:
			var players: Array = PlayerRegistry.get_living_players()
			node.collect(PlayerRegistry.get_nearest_player(node.global_position) if !players.is_empty() else PlayerRegistry.players[0])

func clear_floor() -> void:
	for node in get_parent().get_children():
		if node is Enemy or node is EnemyPlaceholder or node is Attack or node is WeaponPickup \
				or node is Pickup or node is ItemPickup or node is Portal or node is SplashDamage:
			node.queue_free()
	portal = null
	EnemyStore.reset()
