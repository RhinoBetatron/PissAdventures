class_name FloorManager extends Node

## Moves the run from floor to floor: stocks the treasure room, opens the
## portal once the exit room is cleared and builds the next floor.

@export var room_director: RoomDirector
@export var level_generator: LevelGenerator
@export var spawn_positions: SpawnPositions
## items on the treasure room's pedestals; you get to keep one
@export var treasure_choices: int = 2

var portal: Portal

signal portal_opened(portal: Portal)
signal floor_started(current_floor: int)

func _ready() -> void:
	room_director.room_cleared.connect(_on_room_cleared)

func _on_room_cleared(room: FloorPlan.Room) -> void:
	if room == spawn_positions.plan.exit_room and portal == null:
		open_portal()

func open_portal() -> void:
	portal = Portal.new()
	portal.entered.connect(next_floor, CONNECT_DEFERRED)
	get_parent().add_child(portal)
	portal.global_position = SpawnPositions.tile_to_world(spawn_positions.plan.exit_room.get_center())
	DamageNumbers.display_text("PORTAL OPEN", portal.global_position + Vector2(0, -14), Color("#c9f"))
	portal_opened.emit(portal)

## a fresh floor is ready: put the treasure on its pedestals
func _on_spawn_positions_is_ready() -> void:
	for room in spawn_positions.plan.get_rooms_of_type(FloorPlan.RoomType.TREASURE):
		stock_treasure(room)

func stock_treasure(room: FloorPlan.Room) -> void:
	var center: Vector2 = SpawnPositions.tile_to_world(room.get_center())
	var group: Array[ItemPickup] = []
	for i in treasure_choices:
		group.append(ItemPickup.create(Catalog.roll_found(true)))
	for i in group.size():
		var pickup: ItemPickup = group[i]
		pickup.choices = group
		pickup.position = center + Vector2((i - (group.size() - 1) / 2.0) * 32.0, 0)
		get_parent().add_child.call_deferred(pickup)

func next_floor() -> void:
	collect_leftover_pickups()
	clear_floor()
	RunState.advance_floor()
	# every act gets the other tileset
	level_generator.tileset = LevelGenerator.Tileset.STONE if RunState.get_act() % 2 == 0 else LevelGenerator.Tileset.WOOD
	level_generator.generate_level()
	floor_started.emit(RunState.current_floor)

## anything you didn't pick up is collected on the way out, except the
## treasure you chose to leave behind
func collect_leftover_pickups() -> void:
	for node in get_parent().get_children():
		if node is Pickup:
			node.collect()
		elif node is ItemPickup and node.choices.is_empty():
			var players: Array = PlayerRegistry.get_living_players()
			node.collect(PlayerRegistry.get_nearest_player(node.global_position) if !players.is_empty() else PlayerRegistry.players[0])

func clear_floor() -> void:
	for node in get_parent().get_children():
		if node is Enemy or node is EnemyPlaceholder or node is Attack or node is WeaponPickup \
				or node is Pickup or node is ItemPickup or node is Portal or node is SplashDamage:
			node.queue_free()
	portal = null
	EnemyStore.reset()
