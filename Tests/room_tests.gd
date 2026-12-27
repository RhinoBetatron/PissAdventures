extends Node2D
## Headless tests for floor generation and room encounters. Run with:
## godot --headless --path . res://Tests/room_tests.tscn

const MAIN := preload("res://Scenes/Misc/main.tscn")
const BLOB := preload("res://Scenes/Entities/Enemies/blob.tscn")
## seeds x floors the generator property tests run over
const SEEDS: int = 60

var failures: int = 0
var main: Node

func _ready() -> void:
	# never touch the real save file
	SaveData.persist = false
	SaveData.wipe()
	await run("the same seed builds the same floor, another seed a different one", test_deterministic)
	await run("every room can be reached from the start", test_connected)
	await run("doors are the only openings in a room's walls", test_doors_seal)
	await run("rooms get the right roles and never overlap", test_room_roles)
	await run("bigger floors further in, boss room every third floor", test_progression)
	await run("the run starts in the start room", test_start_room, true)
	await run("walking into a fight room locks it and spawns a wave inside", test_lock, true)
	await run("a locked door really blocks the way", test_door_blocks, true)
	await run("clearing every wave opens the doors and drops a reward", test_clear, true)
	await run("teammates in the corridor get pulled into a locked room", test_pull_in, true)
	await run("enemies that appear mid-fight keep the room locked", test_extra_enemies, true)
	await run("rooms without a fight never lock", test_peaceful_rooms, true)
	await run("the treasure room offers a choice of two items", test_treasure, true)
	await run("spawn warnings hold while paused and clean up their enemy", test_spawn_warning, true)
	await run("taking the portal builds a fresh floor and resets the rooms", test_next_floor, true)
	await run("the minimap reveals visited rooms and their neighbours", test_minimap, true)
	await run("locked doors glow until the room is cleared", test_barrier, true)
	await run("the shop sells items and a heart for coupons", test_shop, true)
	await run("shop prices go up with rarity and floor", test_shop_prices, true)
	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func run(name: String, test: Callable, needs_main: bool = false) -> void:
	Global.reset()
	SaveData.wipe()
	if needs_main:
		main = MAIN.instantiate()
		add_child(main)
		await frames(5)
	var ok: bool = await test.call()
	print(("  ok   " if ok else "  FAIL ") + name)
	if !ok: failures += 1
	if needs_main:
		main.queue_free()
		main = null
	get_tree().paused = false
	await frames(3)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func each_plan(check: Callable) -> bool:
	for i in SEEDS:
		var floor_number: int = 1 + i % 12
		var plan := FloorPlan.generate(i * 104729 + 17, floor_number, floor_number % 3 == 0)
		if !check.call(plan):
			print("    failed on seed %d floor %d" % [i * 104729 + 17, floor_number])
			return false
	return true

func player() -> Player:
	return main.get_node("Player")

func director() -> RoomDirector:
	return main.get_node("RoomDirector")

func plan() -> FloorPlan:
	return director().plan

func first_fight_room() -> FloorPlan.Room:
	var rooms: Array = plan().rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)
	return rooms[0] if !rooms.is_empty() else plan().exit_room

func is_blocked(tile: Vector2i) -> bool:
	return main.get_node("World").get_cell_source_id(LevelGenerator.Layer.WALLS, tile) != -1

func living_wave() -> Array:
	return director().wave.filter(func(e): return is_instance_valid(e))

func kill_wave() -> void:
	for enemy in living_wave():
		enemy.die()

#region Generator
func test_deterministic() -> bool:
	var a := FloorPlan.generate(1234, 4)
	var b := FloorPlan.generate(1234, 4)
	var c := FloorPlan.generate(4321, 4)
	var same: bool = a.tiles.keys() == b.tiles.keys() and a.rooms.map(func(r): return r.type) == b.rooms.map(func(r): return r.type)
	return same and a.tiles.keys() != c.tiles.keys()

func test_connected() -> bool:
	return each_plan(func(p: FloorPlan):
		# flood fill the walkable tiles from the start room's middle
		var seen: Dictionary = {p.start_room.get_center(): true}
		var queue: Array[Vector2i] = [p.start_room.get_center()]
		while !queue.is_empty():
			var tile: Vector2i = queue.pop_back()
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next: Vector2i = tile + offset
				if p.tiles.has(next) and !seen.has(next):
					seen[next] = true
					queue.append(next)
		return seen.size() == p.tiles.size() and p.rooms.all(func(r): return seen.has(r.get_center())))

func test_doors_seal() -> bool:
	return each_plan(func(p: FloorPlan):
		for room in p.rooms:
			# every walkable tile just outside the room's bounds must be a door
			var border: Rect2i = room.rect.grow(1)
			for x in range(border.position.x, border.end.x):
				for y in range(border.position.y, border.end.y):
					var tile := Vector2i(x, y)
					if room.rect.has_point(tile) or !p.tiles.has(tile): continue
					var touches_room: bool = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN].any(
						func(o): return room.rect.has_point(tile + o) and p.tiles.has(tile + o))
					if touches_room and !room.doors.has(tile):
						return false
			if room.doors.size() != room.links.size() * 3:
				return false
		return true)

func test_room_roles() -> bool:
	return each_plan(func(p: FloorPlan):
		var T := FloorPlan.RoomType
		var types: Array = p.rooms.map(func(r): return r.type)
		var exits: int = types.count(T.EXIT) + types.count(T.BOSS)
		var deepest: int = p.rooms.map(func(r): return r.depth).max()
		var overlap: bool = false
		for a in p.rooms:
			for b in p.rooms:
				if a != b and a.rect.grow(1).intersects(b.rect):
					overlap = true
		return types.count(T.START) == 1 and exits == 1 and types.count(T.TREASURE) == 1 \
			and p.exit_room.depth == deepest and p.start_room.depth == 0 and !overlap \
			and (p.floor_number >= 2 or (types.count(T.SHOP) == 0 and types.count(T.ELITE) == 0)))

func test_progression() -> bool:
	var small := FloorPlan.generate(99, 1)
	var big := FloorPlan.generate(99, 9)
	var boss := FloorPlan.generate(99, 3, true)
	RunState.current_floor = 6
	var floor_six_boss: bool = RunState.is_boss_floor()
	RunState.current_floor = 5
	var floor_five_boss: bool = RunState.is_boss_floor()
	return small.rooms.size() == 6 and big.rooms.size() == 12 and boss.exit_room.type == FloorPlan.RoomType.BOSS \
		and boss.exit_room.rect.size.x >= 19 and floor_six_boss and !floor_five_boss

func test_minimap() -> bool:
	var minimap: Minimap = main.get_node("UIOverlay/GameUI").minimap
	await frames(2)
	var start: FloorPlan.Room = plan().start_room
	var neighbour: FloorPlan.Room = plan().rooms[start.links[0]]
	var far: Array = plan().rooms.filter(func(r): return r != start and !start.links.has(r.id))
	var starts_known: bool = minimap.visited.has(start.id) and minimap.is_known(neighbour) and !minimap.visited.has(neighbour.id)
	# only the start room is visited, so rooms not next to it stay hidden
	var far_hidden: bool = far.all(func(r): return !minimap.is_known(r))
	player().global_position = SpawnPositions.tile_to_world(neighbour.get_center())
	await frames(2)
	var visited: bool = minimap.visited.has(neighbour.id)
	main.get_node("FloorManager").next_floor()
	await frames(3)
	var reset: bool = minimap.plan == plan() and minimap.visited.size() == 1
	return minimap.director != null and starts_known and far_hidden and visited and reset

## a floor that's sure to have a shop
func shop_room() -> FloorPlan.Room:
	var shops: Array = plan().get_rooms_of_type(FloorPlan.RoomType.SHOP)
	if !shops.is_empty(): return shops[0]
	var room: FloorPlan.Room = plan().rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)[0]
	main.get_node("FloorManager").stock_shop(room)
	return room

func test_shop() -> bool:
	var room := shop_room()
	await frames(2)
	var offers: Array = main.get_children().filter(func(n): return n is ShopOffer and room.has_tile(SpawnPositions.world_to_tile(n.global_position)))
	var items: Array = offers.filter(func(o): return o.item != null)
	var hearts: Array = offers.filter(func(o): return o.item == null)
	var stocked: bool = items.size() == 3 and hearts.size() == 1
	var p := player()
	# broke: nothing happens
	var refused: bool = !items[0].try_buy(p) and p.stash.is_empty() and is_instance_valid(items[0])
	RunState.add_coupons(100)
	var price: int = items[0].price
	var bought: bool = items[0].try_buy(p) and p.stash.size() == 1 and RunState.coupons == 100 - price
	# hearts only sell when you're hurt
	var heart: ShopOffer = hearts[0]
	var full: bool = !heart.try_buy(p)
	var health: HealthComponent = p.hitbox.health_component
	health.damage(60)
	var healed: bool = heart.try_buy(p) and is_equal_approx(health.health, health.MAX_HEALTH - 60 + health.MAX_HEALTH * heart.heal_ratio)
	return stocked and refused and bought and full and healed

func test_shop_prices() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var common := InventoryItem.create(Catalog.get_item(&"whetstone"))
	var legendary := InventoryItem.create(Catalog.get_item(&"whetstone"), ItemData.Rarity.LEGENDARY)
	var first: int = floors.get_shop_price(common)
	RunState.current_floor = 4
	var later: int = floors.get_shop_price(common)
	return first == 8 and later == 8 + 3 * floors.shop_price_per_floor and floors.get_shop_price(legendary) > later

func test_barrier() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var glowing: bool = is_instance_valid(director().barrier) and director().barrier.doors == room.doors
	director().clear_room(room)
	await frames(1)
	return glowing and director().barrier == null and !main.get_children().any(func(n): return n is DoorBarrier and !n.is_queued_for_deletion())
#endregion

#region In game
func test_start_room() -> bool:
	var tile: Vector2i = SpawnPositions.world_to_tile(player().global_position)
	return plan().start_room.has_tile(tile) and director().active_room == null

func test_lock() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var locked: bool = director().active_room == room and room.doors.all(func(d): return is_blocked(d))
	# the first wave appears after the warning
	await get_tree().create_timer(director().wave_gap + main.get_node("EnemySpawner").spawn_warning_time + 0.3).timeout
	var enemies: Array = living_wave()
	var inside: bool = !enemies.is_empty() and enemies.all(func(e): return e.is_inside_tree() and room.has_tile(SpawnPositions.world_to_tile(e.global_position)))
	return locked and inside

func test_door_blocks() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	# stand just inside the middle door tile and walk straight out
	var door: Vector2i = room.doors[1]
	var inward := Vector2i.DOWN
	if door.x >= room.rect.end.x: inward = Vector2i.LEFT
	elif door.x < room.rect.position.x: inward = Vector2i.RIGHT
	elif door.y >= room.rect.end.y: inward = Vector2i.UP
	player().active = false
	player().global_position = SpawnPositions.tile_to_world(door + inward * 2)
	for i in 40:
		player().velocity = -Vector2(inward) * 120.0
		player().move_and_slide()
		await frames(1)
	return room.rect.has_point(SpawnPositions.world_to_tile(player().global_position))

func test_clear() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	var cleared := [false]
	director().room_cleared.connect(func(r): cleared[0] = r == room)
	await frames(3)
	var waves: int = director().get_wave_count(room)
	for i in waves + 2:
		await get_tree().create_timer(director().wave_gap + main.get_node("EnemySpawner").spawn_warning_time + 0.2).timeout
		kill_wave()
		await frames(2)
	await frames(5)
	var open: bool = room.doors.all(func(d): return !is_blocked(d))
	# the reward lands where the player stands, so most of it is collected already
	var coupons: int = RunState.coupons + main.get_children().filter(func(n): return n is Pickup and n.kind == Pickup.Kind.COUPON).size()
	# walking back in doesn't lock it again
	player().global_position = SpawnPositions.tile_to_world(room.get_center()) + Vector2(4, 0)
	await frames(3)
	return cleared[0] and open and director().is_cleared(room) and coupons >= 3 and director().active_room == null

func test_pull_in() -> bool:
	var p2: Player = main.get_node("CoopManager").join(0)
	await frames(2)
	var room := first_fight_room()
	p2.global_position = SpawnPositions.tile_to_world(plan().start_room.get_center())
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	return director().active_room == room and room.rect.has_point(SpawnPositions.world_to_tile(p2.global_position))

func test_extra_enemies() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var extra: Enemy = BLOB.instantiate()
	main.get_node("EnemySpawner").spawn_extra_enemy(extra, SpawnPositions.tile_to_world(room.get_center()) + Vector2(30, 0))
	# kill everything that came from the waves, but not the extra one
	director().waves_left = 0
	for i in 3:
		await get_tree().create_timer(director().wave_gap + main.get_node("EnemySpawner").spawn_warning_time + 0.2).timeout
		for enemy in living_wave():
			if enemy != extra:
				enemy.die()
	var still_locked: bool = director().active_room == room
	extra.die()
	await frames(3)
	return still_locked and director().is_cleared(room)

func test_peaceful_rooms() -> bool:
	var treasure: FloorPlan.Room = plan().get_rooms_of_type(FloorPlan.RoomType.TREASURE)[0]
	player().global_position = SpawnPositions.tile_to_world(treasure.get_center())
	await frames(3)
	return director().active_room == null and director().is_cleared(plan().start_room) and director().is_cleared(treasure)

func test_treasure() -> bool:
	var treasure: FloorPlan.Room = plan().get_rooms_of_type(FloorPlan.RoomType.TREASURE)[0]
	var offered: Array = main.get_children().filter(func(n): return n is ItemPickup)
	var in_room: bool = offered.size() == 2 and offered.all(func(n): return treasure.has_tile(SpawnPositions.world_to_tile(n.global_position)))
	player().global_position = offered[0].global_position
	await frames(30)
	var left: Array = main.get_children().filter(func(n): return n is ItemPickup and !n.is_queued_for_deletion())
	return in_room and player().stash.size() == 1 and left.is_empty()

func test_spawn_warning() -> bool:
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var enemy: Enemy = BLOB.instantiate()
	spawner.spawn_with_warning(enemy, SpawnPositions.tile_to_world(plan().start_room.get_center()))
	get_tree().paused = true
	await get_tree().create_timer(spawner.spawn_warning_time + 0.3).timeout
	var held: bool = !enemy.is_inside_tree()
	get_tree().paused = false
	await get_tree().create_timer(spawner.spawn_warning_time + 0.3).timeout
	var spawned: bool = enemy.is_inside_tree()
	enemy.die()
	# a warning freed early takes its enemy with it
	var other: Enemy = BLOB.instantiate()
	spawner.spawn_with_warning(other, SpawnPositions.tile_to_world(plan().start_room.get_center()))
	var warning: Node = main.get_children().filter(func(n): return n is EnemyPlaceholder)[0]
	warning.free()
	return held and spawned and !is_instance_valid(other)

func test_next_floor() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var floors: FloorManager = main.get_node("FloorManager")
	floors.next_floor()
	await frames(5)
	var tile: Vector2i = SpawnPositions.world_to_tile(player().global_position)
	return RunState.current_floor == 2 and director().active_room == null and plan().floor_number == 2 \
		and plan().start_room.has_tile(tile) and director().get_cleared_count() == 0
#endregion
