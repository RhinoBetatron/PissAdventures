class_name FloorManager extends Node

## Moves the run from floor to floor: stocks the treasure room, opens the
## portal once the exit room is cleared and builds the next floor.

@export var room_director: RoomDirector
@export var level_generator: LevelGenerator
@export var spawn_positions: SpawnPositions
## items on the treasure room's pedestals; you get to keep one
@export var treasure_choices: int = 2
@export_group("Shop")
@export var shop_items: int = 3
## coupon price of an item by rarity on floor 1, plus a bit more every floor
@export var shop_prices: Dictionary = {ItemData.Rarity.COMMON: 8, ItemData.Rarity.RARE: 14, ItemData.Rarity.LEGENDARY: 24}
@export var shop_price_per_floor: int = 2
@export var heart_price: int = 6
@export var key_price: int = 12

var portal: Portal
var power_cut: PowerCut

signal portal_opened(portal: Portal)
signal floor_started(current_floor: int)
signal run_won

func _ready() -> void:
	room_director.room_cleared.connect(_on_room_cleared)

func _on_room_cleared(room: FloorPlan.Room) -> void:
	if room != spawn_positions.plan.exit_room or portal != null: return
	if RunState.current_floor >= RunState.FINAL_FLOOR and !RunState.is_won:
		win()
	else:
		open_portal()

## the final boss is down: bank the run, then offer endless or the menu
func win() -> void:
	RunState.is_won = true
	SaveData.bank_run(RunState.coupons, RunState.current_floor)
	RunState.banked_coupons_mark = RunState.coupons
	RunState.banked_floor_mark = RunState.current_floor
	SaveData.record_win()
	run_won.emit()
	get_tree().paused = true
	Audio.stop_music()
	Audio.play(&"victory")
	var screen := VictoryScreen.new()
	screen.keep_going.connect(_on_keep_going)
	get_parent().add_child(screen)

func _on_keep_going() -> void:
	get_tree().paused = false
	open_portal()

func open_portal() -> void:
	portal = Portal.new()
	portal.entered.connect(next_floor, CONNECT_DEFERRED)
	get_parent().add_child(portal)
	portal.global_position = get_portal_position(spawn_positions.plan.exit_room)
	DamageNumbers.display_text("PORTAL OPEN", portal.global_position + Vector2(0, -14), Color("#c9f"))
	Audio.play(&"portal_open")
	portal_opened.emit(portal)

## two tiles above the middle, out of the way of the reward pile
func get_portal_position(room: FloorPlan.Room) -> Vector2:
	var spot: Vector2i = room.get_center() + Vector2i(0, -2)
	return SpawnPositions.tile_to_world(spot if room.has_tile(spot) else room.get_center())

## a fresh floor is ready: announce it, set up its event, stock its rooms
func _on_spawn_positions_is_ready() -> void:
	announce_floor()
	set_power_cut(RunState.floor_event == FloorEvent.Type.POWER_CUT)
	for room in spawn_positions.plan.get_rooms_of_type(FloorPlan.RoomType.TREASURE):
		stock_treasure(room)
	for room in spawn_positions.plan.get_rooms_of_type(FloorPlan.RoomType.SHOP):
		stock_shop(room)
	for room in spawn_positions.plan.get_rooms_of_type(FloorPlan.RoomType.CLAW_MACHINE):
		place_prop(ClawMachine.new(), room, Vector2(0, -8))
	for room in spawn_positions.plan.get_rooms_of_type(FloorPlan.RoomType.BREAK_ROOM):
		stock_break_room(room)

func stock_treasure(room: FloorPlan.Room) -> void:
	var center: Vector2 = SpawnPositions.tile_to_world(room.get_center())
	var group: Array[ItemPickup] = []
	var choices: int = treasure_choices + (1 if PlayerRegistry.any_player_has(&"fortune_cookie") else 0)
	for i in choices:
		group.append(ItemPickup.create(Catalog.roll_found(true)))
	for i in group.size():
		var pickup: ItemPickup = group[i]
		pickup.choices = group
		pickup.position = center + Vector2((i - (group.size() - 1) / 2.0) * 32.0, 0)
		get_parent().add_child.call_deferred(pickup)

## a row of items for coupons and a heart to heal with
func stock_shop(room: FloorPlan.Room) -> void:
	var center: Vector2 = SpawnPositions.tile_to_world(room.get_center())
	var offers: Array[ShopOffer] = []
	for i in shop_items:
		var item: InventoryItem = Catalog.roll_found(FloorEvent.has_better_items(RunState.floor_event))
		offers.append(ShopOffer.create_item(item, get_shop_price(item)))
	if RunState.floor_event == FloorEvent.Type.GRAND_OPENING:
		offers[0].price = 0
	if FloorEvent.has_hearts(RunState.floor_event):
		offers.append(ShopOffer.create_heart(get_heart_price()))
	# a key for this floor's vault, if it has one
	if !spawn_positions.plan.get_rooms_of_type(FloorPlan.RoomType.VAULT).is_empty():
		offers.append(ShopOffer.create_key(apply_sale(key_price + RunState.current_floor)))
	for i in offers.size():
		offers[i].position = center + Vector2((i - (offers.size() - 1) / 2.0) * 28.0, 0)
		get_parent().add_child.call_deferred(offers[i])
	place_prop(ReturnsDesk.new(), room, Vector2(0, 36))

func place_prop(prop: Node2D, room: FloorPlan.Room, offset: Vector2) -> void:
	prop.position = SpawnPositions.tile_to_world(room.get_center()) + offset
	get_parent().add_child.call_deferred(prop)

## coffee or overtime: take one and the other goes
func stock_break_room(room: FloorPlan.Room) -> void:
	var options: Array[BreakRoomOption] = [BreakRoomOption.create(BreakRoomOption.Kind.HEAL), BreakRoomOption.create(BreakRoomOption.Kind.UPGRADE)]
	for i in options.size():
		options[i].choices = options
		place_prop(options[i], room, Vector2((i - 0.5) * 60.0, 0))

func get_shop_price(item: InventoryItem) -> int:
	return apply_sale(shop_prices[item.rarity] + shop_price_per_floor * (RunState.current_floor - 1))

func get_heart_price() -> int:
	return apply_sale(heart_price + RunState.current_floor)

func apply_sale(price: int) -> int:
	return maxi(roundi(price * FloorEvent.shop_price_multiplier(RunState.floor_event) * SaveData.get_debt_price_multiplier()), 1)

func announce_floor() -> void:
	Audio.play_music(Audio.get_floor_track())
	var subtitle: String = "ACT %d - %s" % [RunState.get_act() + 1, Biome.NAME[Biome.current()]]
	var color: Color = Color.WHITE
	if RunState.is_boss_floor():
		subtitle = "%s AWAITS" % RoomDirector.get_boss_name(RunState.get_act())
		color = Color("#f66")
	elif RunState.floor_event != FloorEvent.Type.NONE:
		subtitle = "%s - %s" % [FloorEvent.NAME[RunState.floor_event], FloorEvent.DESCRIPTION[RunState.floor_event]]
		color = Color("#9be35a")
	get_parent().add_child.call_deferred(FloorBanner.create("FLOOR %d" % RunState.current_floor, subtitle, color))

func set_power_cut(enabled: bool) -> void:
	if enabled and !is_instance_valid(power_cut):
		power_cut = PowerCut.new()
		get_parent().add_child.call_deferred(power_cut)
	elif !enabled and is_instance_valid(power_cut):
		power_cut.queue_free()
		power_cut = null

func next_floor() -> void:
	Audio.play(&"portal_enter")
	collect_leftover_pickups()
	clear_floor()
	RunState.advance_floor()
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
				or node is Pickup or node is ItemPickup or node is ShopOffer or node is Portal or node is SplashDamage \
				or node.is_in_group(ClawMachine.GROUP):
			node.queue_free()
	portal = null
	EnemyStore.reset()
