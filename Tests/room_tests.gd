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
	# level-up tests place the card they pick; a Fanny Pack is used up instead
	for data in Catalog.offer_pool.duplicate():
		if ItemData.INSTANT_SPECIALS.has(data.special):
			Catalog.offer_pool.erase(data)
	await run("the same seed builds the same floor, another seed a different one", test_deterministic)
	await run("every room can be reached from the start", test_connected)
	await run("doors are the only openings in a room's walls", test_doors_seal)
	await run("rooms get the right roles and never overlap", test_room_roles)
	await run("aisle rooms have shelf rows with a gap through the middle", test_aisles)
	await run("vaults only in dead ends from floor 2, never blocking the exit", test_vault_generation)
	await run("side rooms: at most one from floor 2, and always two rooms to fight", test_side_room_generation)
	await run("bigger floors further in, boss room every third floor", test_progression)
	await run("the run starts in the start room", test_start_room, true)
	await run("walking into a fight room locks it and spawns a wave inside", test_lock, true)
	await run("a locked door really blocks the way", test_door_blocks, true)
	await run("clearing every wave opens the doors and drops a reward", test_clear, true)
	await run("teammates in the corridor get pulled into a locked room", test_pull_in, true)
	await run("enemies that appear mid-fight keep the room locked", test_extra_enemies, true)
	await run("enemies that slip out of a locked room are put back", test_containment, true)
	await run("no shooting enemies on the first floor", test_no_ranged_on_floor_one, true)
	await run("rooms without a fight never lock", test_peaceful_rooms, true)
	await run("the treasure room offers a choice of two items", test_treasure, true)
	await run("spawn warnings hold while paused and clean up their enemy", test_spawn_warning, true)
	await run("taking the portal builds a fresh floor and resets the rooms", test_next_floor, true)
	await run("the minimap reveals visited rooms and their neighbours", test_minimap, true)
	await run("locked doors glow until the room is cleared", test_barrier, true)
	await run("the shop sells items and a heart for coupons", test_shop, true)
	await run("shop prices go up with rarity and floor", test_shop_prices, true)
	await run("hearts from cleared rooms heal whoever picks them up", test_heart_pickup, true)
	await run("floor events: none early or on boss floors, every kind turns up", test_event_pick)
	await run("floor events change waves, coupons, prices, XP and enemy health", test_event_effects, true)
	await run("a power cut darkens the floor and lights the players", test_power_cut, true)
	await run("every floor opens with a banner", test_floor_banner, true)
	await run("spikes only in fight rooms from floor 2, never on the safe paths", test_spike_generation)
	await run("spikes hurt players and enemies while the room is locked", test_spikes_hurt, true)
	await run("the second act's boss is King Froggy", test_king_froggy_spawns, true)
	await run("King Froggy can't be hit mid-leap and sends shockwaves on landing", test_king_froggy_moves, true)
	await run("the final act's boss is The Final Bill", test_final_bill_spawns, true)
	await run("the Final Bill prints each line item before it fires", test_final_bill_line_items, true)
	await run("the tax wall stays in the room and leaves a gap", test_final_bill_tax_wall, true)
	await run("a long run adds line items to the bill", test_final_bill_extra_lines, true)
	await run("paying the bill at half health ends the fight", test_final_bill_pay_off, true)
	await run("turning the bill down makes it overdue and faster", test_final_bill_overdue, true)
	await run("rooms, kills and items are counted for the end screens", test_run_stats, true)
	await run("beating the floor 9 boss wins the run, banks it and offers endless", test_victory, true)
	await run("dying in endless after a win only banks what's new", test_endless_banking, true)
	await run("a store map shows the whole floor on the minimap", test_store_map, true)
	await run("a security badge takes 25% off in the shop, even mid-floor", test_security_badge, true)
	await run("escape pauses and resumes; start only pauses for players who joined", test_pause_menu, true)
	await run("tips show once per save, the first time something happens", test_hints, true)
	await run("a vault stays sealed without a key and opens with one", test_vault_door, true)
	await run("elite rooms drop keys, and the shop sells one when there's a vault", test_key_sources, true)
	await run("the claw machine takes coupons, gives prizes and runs out", test_claw_machine, true)
	await run("the break room heals or ranks up a trinket, not both", test_break_room, true)
	await run("the returns desk opens the backpack with double sell prices", test_returns_desk, true)
	await run("black friday: huge waves, double coupons, every enemy drops one", test_black_friday, true)
	await run("health inspection: no hearts from rooms or shops, better items", test_health_inspection, true)
	await run("grand opening: the first item in a shop is free", test_grand_opening, true)
	await run("stocktake: nothing in the backpack moves, new items still go in", test_stocktake, true)
	await run("claw machines and desks are cleared with the floor", test_props_cleared, true)
	await run("the boss room spawns the boss with its health bar", test_boss_spawns, true)
	await run("the boss fires rings, charges and summons blobs into the fight", test_boss_moves, true)
	await run("the boss enrages below half health and is armoured in front", test_boss_enrage, true)
	await run("beating the boss opens the portal and drops a legendary", test_boss_clear, true)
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

func render_frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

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

func test_aisles() -> bool:
	var checked: int = 0
	for i in 300:
		var plan := FloorPlan.generate(i * 6151, 5)
		for room in plan.rooms:
			if room.shape != FloorPlan.Shape.AISLES: continue
			checked += 1
			var walls: int = 0
			for x in range(room.rect.position.x, room.rect.end.x):
				for y in range(room.rect.position.y, room.rect.end.y):
					if !room.has_tile(Vector2i(x, y)): walls += 1
			# shelves exist, the middle stays walkable
			if walls == 0 or !room.has_tile(room.get_center()):
				return false
		if checked >= 10: break
	return checked >= 10

func test_vault_generation() -> bool:
	var vaults := [0]
	var ok: bool = each_plan(func(p: FloorPlan):
		for room in p.get_rooms_of_type(FloorPlan.RoomType.VAULT):
			vaults[0] += 1
			if p.floor_number < 2 or room.links.size() != 1 or room.is_fight():
				return false
			# with the vault sealed, every other room is still reachable
			var blocked: Dictionary = {}
			for door in room.doors: blocked[door] = true
			var seen: Dictionary = {p.start_room.get_center(): true}
			var queue: Array[Vector2i] = [p.start_room.get_center()]
			while !queue.is_empty():
				var tile: Vector2i = queue.pop_back()
				for o in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = tile + o
					if p.tiles.has(next) and !blocked.has(next) and !seen.has(next):
						seen[next] = true
						queue.append(next)
			for other in p.rooms:
				if other != room and !seen.has(other.get_center()):
					return false
		return true)
	return ok and vaults[0] >= 5

func test_progression() -> bool:
	var small := FloorPlan.generate(99, 1)
	var big := FloorPlan.generate(99, 9)
	var boss := FloorPlan.generate(99, 3, true)
	RunState.current_floor = 6
	var floor_six_boss: bool = RunState.is_boss_floor()
	RunState.current_floor = 5
	var floor_five_boss: bool = RunState.is_boss_floor()
	return small.rooms.size() == 6 and big.rooms.size() == 10 and boss.exit_room.type == FloorPlan.RoomType.BOSS \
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
	# the minimap updates in _process, which physics frames can outrun
	await render_frames(3)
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
	# stocking adds the offers deferred, at the end of a rendered frame
	await render_frames(2)
	# real shop rooms are rectangles; the fallback room may be a cave, so
	# count every offer rather than checking which tile each landed on
	var offers: Array = main.get_children().filter(func(n): return n is ShopOffer)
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

func test_heart_pickup() -> bool:
	var health: HealthComponent = player().hitbox.health_component
	health.damage(50)
	var heart := Pickup.create(Pickup.Kind.HEART, 1, Callable())
	main.add_child(heart)
	heart.global_position = player().global_position + Vector2(20, 0)
	await frames(40)
	# elite rooms always drop one
	var elite_room: FloorPlan.Room = plan().rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)[0]
	elite_room.type = FloorPlan.RoomType.ELITE
	director().drop_reward(elite_room, Vector2(9999, 9999))
	await frames(2)
	var dropped: bool = main.get_children().any(func(n): return n is Pickup and n.kind == Pickup.Kind.HEART)
	return !is_instance_valid(heart) and is_equal_approx(health.health, 50 + health.MAX_HEALTH * Pickup.HEART_HEAL) and dropped

func test_event_pick() -> bool:
	var E := FloorEvent.Type
	var seen: Dictionary = {}
	var none_count: int = 0
	for i in 400:
		var type: FloorEvent.Type = FloorEvent.pick(i * 31337, 2 + i % 5, false)
		seen[type] = true
		if type == E.NONE: none_count += 1
	var quiet: bool = FloorEvent.pick(5, 1, false) == E.NONE and FloorEvent.pick(5, 3, true) == E.NONE
	var same: bool = FloorEvent.pick(777, 4, false) == FloorEvent.pick(777, 4, false)
	return quiet and same and seen.size() == E.size() and none_count > 120 and none_count < 280

func test_event_effects() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var hook: ExperienceHook = main.get_node("ExperienceHook")
	var room := first_fight_room()
	var item := InventoryItem.create(Catalog.get_item(&"whetstone"))
	RunState.floor_event = FloorEvent.Type.NONE
	var budget: int = director().get_wave_budget(room, 0)
	var price: int = floors.get_shop_price(item)
	var health: float = RunState.get_enemy_health_multiplier()
	RunState.floor_event = FloorEvent.Type.RUSH_HOUR
	var rush: bool = director().get_wave_budget(room, 0) == roundi(budget * 1.4)
	RunState.floor_event = FloorEvent.Type.CLEARANCE
	var sale: bool = floors.get_shop_price(item) == roundi(price * 0.5)
	RunState.floor_event = FloorEvent.Type.OVERTIME
	var before: int = hook.real_exp
	hook.gain_exp(100)
	var overtime: bool = hook.real_exp - before == 150 and is_equal_approx(RunState.get_enemy_health_multiplier(), health * 1.25)
	RunState.floor_event = FloorEvent.Type.NONE
	return rush and sale and overtime

func test_power_cut() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	floors.set_power_cut(true)
	# lights are added in _process and removed with queue_free, both on
	# rendered frames, which physics frames can outpace
	await render_frames(3)
	var dark: bool = is_instance_valid(floors.power_cut) and floors.power_cut.darkness.color == PowerCut.DARKNESS
	var lit: bool = player().get_children().any(func(n): return n is PointLight2D)
	floors.set_power_cut(false)
	await render_frames(3)
	var restored: bool = floors.power_cut == null and !player().get_children().any(func(n): return n is PointLight2D and !n.is_queued_for_deletion())
	return dark and lit and restored

func test_floor_banner() -> bool:
	var first: bool = main.get_children().any(func(n): return n is FloorBanner)
	main.get_node("FloorManager").next_floor()
	await frames(3)
	var banners: Array = main.get_children().filter(func(n): return n is FloorBanner and n.title == "FLOOR 2")
	return first and banners.size() == 1

func test_spike_generation() -> bool:
	# arrays because lambdas capture plain ints by value
	var rooms_with_spikes := [0]
	var fight_rooms := [0]
	var ok: bool = each_plan(func(p: FloorPlan):
		for room in p.rooms:
			if room.type in [FloorPlan.RoomType.COMBAT, FloorPlan.RoomType.ELITE] and p.floor_number >= 2:
				fight_rooms[0] += 1
			if room.spikes.is_empty(): continue
			rooms_with_spikes[0] += 1
			if p.floor_number < 2 or !(room.type in [FloorPlan.RoomType.COMBAT, FloorPlan.RoomType.ELITE]):
				return false
			for tile in room.spikes:
				if room.safe_tiles.has(tile) or !room.has_tile(tile):
					return false
			# the middle and the way in are always clear
			if room.spikes.has(room.get_center()):
				return false
		return true)
	var share: float = float(rooms_with_spikes[0]) / maxf(fight_rooms[0], 1)
	return ok and share > 0.2 and share < 0.6

func test_spikes_hurt() -> bool:
	var room := first_fight_room()
	# two spikes off the safe paths: one for the player, one for an enemy far
	# enough away that its contact damage can't reach the player mid-test
	var spike := Vector2i(-1, -1)
	var enemy_spike := Vector2i(-1, -1)
	for tile in room.tiles:
		if room.safe_tiles.has(tile): continue
		if spike == Vector2i(-1, -1):
			spike = tile
		elif Vector2(tile).distance_to(Vector2(spike)) >= 4.0:
			enemy_spike = tile
			break
	room.spikes.assign([spike, enemy_spike])
	director().build_spike_fields()
	await frames(2)
	var field: SpikeField = director().spike_fields[0]
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var health: HealthComponent = player().hitbox.health_component
	player().active = false
	player().global_position = SpawnPositions.tile_to_world(spike)
	var enemy: Enemy = BLOB.instantiate()
	main.get_node("EnemySpawner").spawn_extra_enemy(enemy, SpawnPositions.tile_to_world(enemy_spike))
	enemy.set_physics_process(false)
	enemy.get_node("StateMachine").process_mode = Node.PROCESS_MODE_DISABLED
	var enemy_health: HealthComponent = enemy.get_node("HealthComponent")
	var enemy_before: float = enemy_health.health
	field.set_phase(SpikeField.Phase.UP)
	await frames(3)
	var stabbed: bool = is_equal_approx(health.health, health.MAX_HEALTH - field.player_damage)
	var enemy_stabbed: bool = is_equal_approx(enemy_health.health, enemy_before - field.enemy_damage)
	# once per cycle, however long you stand there
	await frames(10)
	var once: bool = is_equal_approx(health.health, health.MAX_HEALTH - field.player_damage)
	# cleared rooms are safe
	director().clear_room(room)
	await frames(2)
	field.set_phase(SpikeField.Phase.UP)
	player().hitbox.invincible = false
	await frames(3)
	var safe: bool = field.phase == SpikeField.Phase.DOWN and is_equal_approx(health.health, health.MAX_HEALTH - field.player_damage)
	return stabbed and enemy_stabbed and once and safe

func test_store_map() -> bool:
	var minimap: Minimap = main.get_node("UIOverlay/GameUI").minimap
	await frames(2)
	var hidden: bool = !plan().rooms.all(func(r): return minimap.is_known(r))
	player().backpack.auto_place(InventoryItem.create(Catalog.get_item(&"store_map")))
	var revealed: bool = plan().rooms.all(func(r): return minimap.is_known(r))
	var text: bool = Catalog.get_item(&"store_map").get_description().contains("whole floor")
	return hidden and revealed and text

func test_security_badge() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var room := shop_room()
	await render_frames(2)
	var offer: ShopOffer = main.get_children().filter(func(n): return n is ShopOffer and n.item != null)[0]
	var full_price: int = offer.get_price()
	player().backpack.auto_place(InventoryItem.create(Catalog.get_item(&"security_badge")))
	var discounted: int = offer.get_price()
	RunState.add_coupons(discounted)
	var bought: bool = offer.try_buy(player()) and RunState.coupons == 0
	return discounted == roundi(full_price * 0.75) and bought

func press(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func test_pause_menu() -> bool:
	var menu: PauseMenu = main.get_node("PauseMenu")
	press(KEY_ESCAPE)
	await render_frames(2)
	var paused: bool = menu.is_open and get_tree().paused and menu.root.visible
	press(KEY_ESCAPE)
	await render_frames(2)
	var resumed: bool = !menu.is_open and !get_tree().paused
	# Start on a pad that hasn't joined joins, and that same press doesn't pause
	var start := InputEventJoypadButton.new()
	start.device = 3
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	Input.parse_input_event(start)
	Input.flush_buffered_events()
	await render_frames(2)
	var not_for_strangers: bool = !menu.is_open and PlayerRegistry.players.size() == 2 and !get_tree().paused
	# no pausing over the death screen (everyone, including the new joiner)
	for p in PlayerRegistry.players:
		p.alive = false
	press(KEY_ESCAPE)
	await render_frames(2)
	var not_when_dead: bool = !menu.is_open
	for p in PlayerRegistry.players:
		p.alive = true
	return paused and resumed and not_for_strangers and not_when_dead

func test_hints() -> bool:
	var hints: Hints = main.get_node("Hints")
	await render_frames(2)
	var controls: bool = SaveData.has_seen_hint(&"controls") and hints.label.text == Hints.TEXT[&"controls"]
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var locked: bool = SaveData.has_seen_hint(&"locked") and hints.queue.has(&"locked")
	# seen once means never again, even on a fresh run
	var queued: int = hints.queue.size()
	hints.show_once(&"locked")
	var once: bool = hints.queue.size() == queued
	player().receive_item(InventoryItem.create(Catalog.get_item(&"whetstone")))
	await render_frames(2)
	return controls and locked and once and SaveData.has_seen_hint(&"found")

## a vault on the current floor, made from a plain combat room if the floor
## has none (not the treasure room, whose pedestals would count as loot)
func vault_room() -> FloorPlan.Room:
	var vaults: Array = plan().get_rooms_of_type(FloorPlan.RoomType.VAULT)
	if !vaults.is_empty(): return vaults[0]
	var dead_end: FloorPlan.Room = plan().rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)[0]
	dead_end.type = FloorPlan.RoomType.VAULT
	director().seal_vaults()
	return dead_end

func test_vault_door() -> bool:
	var room := vault_room()
	await frames(2)
	var door: VaultDoor = director().vault_doors[0]
	var sealed: bool = room.doors.all(func(d): return is_blocked(d))
	var refused: bool = !door.try_open(player()) and !door.is_open
	# counted before and after: the stand-in room may be a cave, where an
	# item can land on a wall tile, so don't count by tile
	var items_before: int = main.get_children().filter(func(n): return n is ItemPickup).size()
	RunState.add_key()
	player().global_position = SpawnPositions.tile_to_world(room.doors[1]) + (SpawnPositions.tile_to_world(room.doors[1]) - SpawnPositions.tile_to_world(room.get_center())).normalized() * 16.0
	await frames(3)
	var opened: bool = !is_instance_valid(door) and RunState.keys == 0 and room.doors.all(func(d): return !is_blocked(d))
	await frames(2)
	var loot: int = main.get_children().filter(func(n): return n is ItemPickup).size() - items_before
	return sealed and refused and opened and loot == VaultDoor.ITEMS

func test_key_sources() -> bool:
	var elite_room: FloorPlan.Room = plan().rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)[0]
	elite_room.type = FloorPlan.RoomType.ELITE
	director().drop_reward(elite_room, Vector2(9999, 9999))
	await frames(2)
	var key_dropped: bool = main.get_children().any(func(n): return n is Pickup and n.kind == Pickup.Kind.KEY)
	vault_room()
	var shop: FloorPlan.Room = plan().rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)[0]
	main.get_node("FloorManager").stock_shop(shop)
	await frames(2)
	var key_offer: Array = main.get_children().filter(func(n): return n is ShopOffer and n.is_key)
	RunState.add_coupons(100)
	var bought: bool = !key_offer.is_empty() and key_offer[0].try_buy(player()) and RunState.keys == 1
	return key_dropped and bought

## rebuilds the current run as floor 3, which ends in the boss
func go_to_boss_floor(floor_number: int = 3) -> FloorPlan.Room:
	RunState.current_floor = floor_number
	main.get_node("LevelGenerator").generate_level()
	await frames(3)
	return plan().exit_room

func enter_boss_room(floor_number: int = 3) -> Enemy:
	var room: FloorPlan.Room = await go_to_boss_floor(floor_number)
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await get_tree().create_timer(director().wave_gap + 0.3).timeout
	return director().boss

func test_king_froggy_spawns() -> bool:
	var king: Enemy = await enter_boss_room(6)
	var bar: Array = main.get_children().filter(func(n): return n is BossBar)
	return king is KingFroggy and bar.size() == 1 and bar[0].label.text == "KING FROGGY" \
		and RoomDirector.get_boss_name(0) == "THE REGIONAL MANAGER" and RoomDirector.get_boss_name(2) == "THE FINAL BILL"

func test_king_froggy_moves() -> bool:
	var king: KingFroggy = await enter_boss_room(6)
	king.set_physics_process(false)
	king.start_hop()
	var untouchable: bool = !king.hitbox.can_take_damage()
	# counted as they appear: one landing next to a wall can break at once
	var spawned := [0]
	var counter := func(node: Node): if node is Attack and !node.is_player_attack: spawned[0] += 1
	main.child_entered_tree.connect(counter)
	var wave_before: int = director().wave.size()
	king.hops = king.summon_every - 1
	king.land()
	main.child_entered_tree.disconnect(counter)
	await frames(2)
	var bullets: int = spawned[0]
	var summoned: bool = director().wave.size() == wave_before + king.summon_count
	var landed: bool = king.hitbox.can_take_damage()
	king.health.damage(king.health.MAX_HEALTH * 0.55)
	king.set_physics_process(true)
	await frames(2)
	# squash and stretch keep the king king-sized
	await get_tree().create_timer(0.3).timeout
	var still_big: bool = king.sprite.scale.is_equal_approx(Vector2(3, 3))
	return untouchable and bullets == 10 and summoned and landed and king.is_enraged and king.shockwave_bullets == 14 and still_big

func test_run_stats() -> bool:
	var room := first_fight_room()
	director().clear_room(room)
	var b: Enemy = BLOB.instantiate()
	main.get_node("EnemySpawner").enemy_spawned.emit(b)
	main.add_child(b)
	b.global_position = player().global_position + Vector2(400, 400)
	await frames(1)
	b.die()
	player().receive_item(InventoryItem.create(Catalog.get_item(&"whetstone")))
	await get_tree().create_timer(0.5).timeout
	var text: String = RunState.get_stats_text()
	return RunState.rooms_cleared == 1 and RunState.enemies_killed == 1 and RunState.items_found == 1 \
		and RunState.run_time > 0.3 and text.contains("ROOMS 1") and text.contains("KILLS 1")

## floor 9, the final boss: clear it without the boss fight
func win_final_floor() -> FloorManager:
	await go_to_boss_floor(RunState.FINAL_FLOOR)
	RunState.add_coupons(40)
	director().clear_room(plan().exit_room)
	await frames(2)
	return main.get_node("FloorManager")

func test_victory() -> bool:
	var floors: FloorManager = await win_final_floor()
	var screens: Array = main.get_children().filter(func(n): return n is VictoryScreen)
	var won: bool = RunState.is_won and SaveData.wins == 1 and get_tree().paused and screens.size() == 1 and floors.portal == null
	var banked: bool = SaveData.last_banked == SaveData.get_bank_amount(40, RunState.FINAL_FLOOR)
	screens[0].keep_going_button.pressed.emit()
	await frames(2)
	return won and banked and !get_tree().paused and is_instance_valid(floors.portal)

func test_endless_banking() -> bool:
	var floors: FloorManager = await win_final_floor()
	main.get_children().filter(func(n): return n is VictoryScreen)[0].keep_going_button.pressed.emit()
	await frames(2)
	var after_win: int = SaveData.banked_coupons
	# two more floors and 20 more coupons, then a death
	RunState.current_floor = RunState.FINAL_FLOOR + 2
	RunState.add_coupons(20)
	SaveData._on_run_ended()
	return SaveData.banked_coupons - after_win == SaveData.get_bank_amount(20, RunState.FINAL_FLOOR + 2, RunState.FINAL_FLOOR)

func test_boss_spawns() -> bool:
	var boss: Boss = await enter_boss_room() as Boss
	var room: FloorPlan.Room = plan().exit_room
	var is_boss_room: bool = room.type == FloorPlan.RoomType.BOSS
	var spawned: bool = is_instance_valid(boss) and director().wave.has(boss) and room.has_tile(SpawnPositions.world_to_tile(boss.global_position))
	var bar: Array = main.get_children().filter(func(n): return n is BossBar)
	var scaled: bool = boss.health.MAX_HEALTH == roundi(900 * RunState.get_enemy_health_multiplier())
	return is_boss_room and spawned and bar.size() == 1 and scaled and director().active_room == room

func test_boss_moves() -> bool:
	var boss: Boss = await enter_boss_room() as Boss
	boss.set_physics_process(false)
	var before: int = main.get_children().filter(func(n): return n is Attack and !n.is_player_attack).size()
	boss.fire_ring(0.0)
	var bullets: int = main.get_children().filter(func(n): return n is Attack and !n.is_player_attack).size() - before
	var wave_before: int = director().wave.size()
	await boss.summon()
	await frames(2)
	var summoned: bool = director().wave.size() == wave_before + boss.summon_count
	boss.charge()
	await get_tree().create_timer(boss.telegraph_time + 0.1).timeout
	var charging: bool = boss.is_charging
	await get_tree().create_timer(boss.charge_time + 0.1).timeout
	return bullets == boss.ring_bullets and summoned and charging and !boss.is_charging

func test_boss_enrage() -> bool:
	var boss: Boss = await enter_boss_room() as Boss
	var bullets: int = boss.ring_bullets
	boss.health.damage(boss.health.MAX_HEALTH * 0.55)
	await frames(2)
	var enraged: bool = boss.is_enraged and boss.ring_bullets == bullets + 4 and boss.speed_factor > 1.0
	# a shot flying into its face is halved, one into its back isn't
	boss.set_process(false)
	boss.facing = Vector2.RIGHT
	var front_shot: RangedAttack = load("res://Scenes/Attacks/ninja_star_attack.tscn").instantiate()
	front_shot.rotation = PI
	front_shot.position = boss.global_position + Vector2(200, -400)
	main.add_child(front_shot)
	var front: float = boss.modify_incoming_damage(10.0, front_shot)
	var back_shot: RangedAttack = load("res://Scenes/Attacks/ninja_star_attack.tscn").instantiate()
	back_shot.position = boss.global_position + Vector2(-200, -400)
	main.add_child(back_shot)
	var back: float = boss.modify_incoming_damage(10.0, back_shot)
	front_shot.queue_free()
	back_shot.queue_free()
	return enraged and is_equal_approx(front, 5.0) and is_equal_approx(back, 10.0)

func test_boss_clear() -> bool:
	var boss: Boss = await enter_boss_room() as Boss
	var floors: FloorManager = main.get_node("FloorManager")
	# the boss's XP would level you up and pause the game mid-test
	main.get_node("ExperienceHook").exp_modifier = 0.0
	await boss.summon()
	await frames(2)
	for enemy in living_wave():
		enemy.die()
	await frames(4)
	var legendary: Array = main.get_children().filter(func(n): return n is ItemPickup and n.item.rarity == ItemData.Rarity.LEGENDARY)
	var cleared: bool = director().is_cleared(plan().exit_room) and is_instance_valid(floors.portal)
	# standing right where the portal opens doesn't whisk you away at once
	player().global_position = floors.portal.global_position if is_instance_valid(floors.portal) else player().global_position
	await frames(10)
	var still_here: bool = RunState.current_floor == 3
	var bar_gone: bool = !main.get_children().any(func(n): return n is BossBar and !n.is_queued_for_deletion())
	await get_tree().create_timer(Portal.ARM_TIME + 0.2).timeout
	return cleared and legendary.size() >= 1 and bar_gone and still_here and RunState.current_floor == 4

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

func test_containment() -> bool:
	var room := first_fight_room()
	player().global_position = SpawnPositions.tile_to_world(room.get_center())
	await frames(3)
	var escapee: Enemy = BLOB.instantiate()
	# out in the corridor behind a locked door
	var corridor: Vector2 = SpawnPositions.tile_to_world(room.doors[1]) + (SpawnPositions.tile_to_world(room.doors[1]) - SpawnPositions.tile_to_world(room.get_center())).normalized() * 32.0
	main.get_node("EnemySpawner").spawn_extra_enemy(escapee, corridor)
	await get_tree().create_timer(RoomDirector.CONTAINMENT_INTERVAL + 0.2).timeout
	return director().wave.has(escapee) and room.has_tile(SpawnPositions.world_to_tile(escapee.global_position))

func test_no_ranged_on_floor_one() -> bool:
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var first_floor: Array = []
	for i in 60:
		var enemy: Enemy = spawner.pick_enemy()
		first_floor.append(enemy.attack_scene != null)
		enemy.free()
	RunState.current_floor = 2
	var later: Array = []
	for i in 60:
		var enemy: Enemy = spawner.pick_enemy()
		later.append(enemy.attack_scene != null)
		enemy.free()
	return !first_floor.has(true) and later.has(true)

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
	# the other choice vanishes with a tween, on rendered frames
	await render_frames(5)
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

func count_enemy_bullets() -> int:
	return main.get_children().filter(func(n): return n is Attack and !n.is_player_attack and !n.is_queued_for_deletion()).size()

func test_final_bill_spawns() -> bool:
	var bill: Enemy = await enter_boss_room(9)
	var bar: Array = main.get_children().filter(func(n): return n is BossBar)
	return bill is FinalBill and bar.size() == 1 and bar[0].label.text == "THE FINAL BILL" \
		and Biome.current() == Biome.Type.LANDFILL

func test_final_bill_line_items() -> bool:
	var bill: FinalBill = await enter_boss_room(9)
	bill.set_physics_process(false)
	player().active = false
	var before: int = count_enemy_bullets()
	bill.move_index = FinalBill.MOVES.find(FinalBill.Move.SERVICE_CHARGE)
	bill.do_next_move()
	# nothing fires while the line item is up
	await frames(10)
	var waited: bool = count_enemy_bullets() == before and bill.is_busy
	await get_tree().create_timer(bill.telegraph_time + 0.1).timeout
	var fired: bool = count_enemy_bullets() >= before + bill.ring_bullets - 2
	return waited and fired and !bill.is_busy

func test_final_bill_tax_wall() -> bool:
	var bill: FinalBill = await enter_boss_room(9)
	bill.set_physics_process(false)
	player().active = false
	var before: Array = main.get_children().filter(func(n): return n is Attack)
	bill.tax()
	var wall: Array = main.get_children().filter(func(n): return n is Attack and !before.has(n))
	var room: FloorPlan.Room = bill.room
	var inside: bool = wall.all(func(b): return room.has_tile(SpawnPositions.world_to_tile(b.position)))
	# all on one side, moving the same way
	var same_way: bool = wall.all(func(b): return is_equal_approx(b.rotation, wall[0].rotation))
	var rows: int = int(bill.get_room_world_rect().size.y / bill.wall_spacing)
	return wall.size() >= 4 and wall.size() <= rows - bill.wall_gap and inside and same_way

func test_final_bill_extra_lines() -> bool:
	RunState.run_time = 11.0 * 60.0
	var bill: FinalBill = await enter_boss_room(9)
	var base: FinalBill = load("res://Scenes/Entities/Enemies/final_bill.tscn").instantiate()
	var ok: bool = bill.extra_lines == 2 and bill.ring_bullets == base.ring_bullets + 4 \
		and bill.get_extra_lines(0.0) == 0 and bill.get_extra_lines(99999.0) == bill.max_extra_lines
	base.free()
	RunState.run_time = 0.0
	return ok

func test_final_bill_pay_off() -> bool:
	var bill: FinalBill = await enter_boss_room(9)
	var room: FloorPlan.Room = bill.room
	player().active = false
	bill.health.health = bill.health.MAX_HEALTH * 0.4
	await frames(3)
	var payment: BillPayment = bill.payment
	var offered: bool = is_instance_valid(payment)
	# too broke to pay: nothing happens
	RunState.coupons = bill.min_payment - 1
	player().global_position = payment.global_position
	await frames(5)
	var refused: bool = is_instance_valid(bill) and RunState.coupons == bill.min_payment - 1
	player().global_position += Vector2(40, 0)
	RunState.coupons = 120
	await frames(2)
	player().global_position = payment.global_position
	await frames(5)
	var paid: bool = RunState.coupons == 0 and !is_instance_valid(payment)
	await get_tree().create_timer(0.5).timeout
	return offered and refused and paid and !is_instance_valid(bill) and director().is_cleared(room)

func test_final_bill_overdue() -> bool:
	var bill: FinalBill = await enter_boss_room(9)
	player().active = false
	player().global_position += Vector2(200, 0)
	bill.payment_window = 0.3
	var speed: float = bill.speed_factor
	bill.health.health = bill.health.MAX_HEALTH * 0.4
	await get_tree().create_timer(0.6).timeout
	return is_instance_valid(bill) and bill.is_enraged and bill.speed_factor > speed and !is_instance_valid(bill.payment)

func test_side_room_generation() -> bool:
	var counts := [0, 0]
	var ok: bool = each_plan(func(p: FloorPlan):
		var side: Array = p.rooms.filter(func(r): return FloorPlan.SIDE_ROOMS.has(r.type))
		counts[0] += 1 if p.floor_number >= 2 else 0
		counts[1] += side.size()
		var fights: int = p.rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT or r.type == FloorPlan.RoomType.ELITE).size()
		return side.size() <= 1 and (p.floor_number >= 2 or side.is_empty()) and (side.is_empty() or fights >= 2) \
			and side.all(func(r): return !r.is_fight()))
	# roughly SIDE_ROOM_CHANCE of the floors that can have one do
	return ok and counts[1] >= counts[0] * 0.3 and counts[1] <= counts[0] * 0.9

func make_prop(prop: Node2D, offset: Vector2) -> Node2D:
	main.add_child(prop)
	prop.global_position = player().global_position + offset
	return prop

func test_claw_machine() -> bool:
	player().active = false
	var claw: ClawMachine = make_prop(ClawMachine.new(), Vector2(60, 0))
	claw.win_chance = 1.0
	claw.legendary_chance = 0.0
	claw.plays = 2
	claw.plays_left = 2
	# broke: nothing happens
	RunState.coupons = 0
	player().global_position = claw.global_position
	await frames(3)
	var refused: bool = claw.plays_left == 2 and !claw.is_grabbing
	# with coupons, a go takes the price and wins an item
	player().global_position += Vector2(60, 0)
	await frames(2)
	RunState.coupons = 100
	var items_before: Array = main.get_children().filter(func(n): return n is ItemPickup)
	var won := [0]
	claw.played.connect(func(item): if item != null: won[0] += 1)
	for go in 3:
		player().global_position = claw.global_position
		await frames(3)
		# step away straight away so the player doesn't pick the prize up
		player().global_position += Vector2(60, 0)
		await get_tree().create_timer(ClawMachine.GRAB_TIME + 0.2).timeout
	# walking back up to the machine can pick up the last prize, which is fine
	var prizes: int = main.get_children().filter(func(n): return n is ItemPickup and !items_before.has(n)).size() + player().stash.size()
	return refused and won[0] == 2 and claw.plays_left == 0 and RunState.coupons == 100 - 2 * claw.get_price() and prizes == 2

func test_break_room() -> bool:
	var p := player()
	p.active = false
	var health: HealthComponent = p.hitbox.health_component
	health.health = 5
	var floors: FloorManager = main.get_node("FloorManager")
	var room: FloorPlan.Room = director().plan.exit_room
	floors.stock_break_room(room)
	await frames(2)
	var options: Array = main.get_children().filter(func(n): return n is BreakRoomOption)
	var heal: BreakRoomOption = options.filter(func(o): return o.kind == BreakRoomOption.Kind.HEAL)[0]
	heal.take(p)
	await frames(2)
	var healed: bool = is_equal_approx(health.health, health.MAX_HEALTH)
	var others_gone: bool = main.get_children().filter(func(n): return n is BreakRoomOption and !n.is_queued_for_deletion()).is_empty()
	# overtime ranks up the lowest-rarity trinket
	var trinket: InventoryItem = p.backpack.items.filter(func(i): return !i.is_weapon())[0]
	trinket.rarity = ItemData.Rarity.COMMON
	var target: InventoryItem = BreakRoomOption.find_upgrade_target(p.backpack)
	var upgrade := BreakRoomOption.create(BreakRoomOption.Kind.UPGRADE)
	main.add_child(upgrade)
	upgrade.global_position = p.global_position + Vector2(300, 300)
	upgrade.take(p)
	var ranked: bool = target != null and target.rarity == ItemData.Rarity.RARE
	return options.size() == 2 and healed and others_gone and ranked

func test_returns_desk() -> bool:
	var p := player()
	p.active = false
	var desk: ReturnsDesk = make_prop(ReturnsDesk.new(), Vector2(60, 0))
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var ui: BackpackUI = flow.backpack_ui
	p.global_position = desk.global_position
	await frames(3)
	var opened: bool = ui.visible and get_tree().paused and ui.sell_multiplier == ReturnsDesk.SELL_MULTIPLIER
	var trinket: InventoryItem = p.backpack.items.filter(func(i): return !i.is_weapon())[0]
	var normal: int = trinket.get_sell_value()
	var coupons: int = RunState.coupons
	ui.cursor = trinket.cell
	ui.interact()
	ui.sell_held()
	var doubled: bool = RunState.coupons == coupons + normal * 2
	ui.try_close()
	await frames(2)
	# shops always have one
	var floors: FloorManager = main.get_node("FloorManager")
	floors.stock_shop(director().plan.exit_room)
	await frames(2)
	var in_shop: bool = main.get_children().filter(func(n): return n is ReturnsDesk).size() == 2
	return opened and doubled and ui.sell_multiplier == 1.0 and !get_tree().paused and in_shop

func test_props_cleared() -> bool:
	# the next floor may well have its own, so check these two in particular
	var props: Array = [make_prop(ClawMachine.new(), Vector2(300, 300)), make_prop(ReturnsDesk.new(), Vector2(-300, 300))]
	main.get_node("FloorManager").next_floor()
	await frames(3)
	return props.all(func(prop): return !is_instance_valid(prop))

func test_black_friday() -> bool:
	var room: FloorPlan.Room = first_fight_room()
	RunState.floor_event = FloorEvent.Type.NONE
	var normal: int = director().get_wave_budget(room, 0)
	RunState.floor_event = FloorEvent.Type.BLACK_FRIDAY
	var friday: int = director().get_wave_budget(room, 0)
	var ok: bool = friday > normal * 1.5 and FloorEvent.coupon_multiplier(RunState.floor_event) == 2.0 \
		and FloorEvent.enemy_coupon_chance(RunState.floor_event, 0.3) == 1.0
	RunState.floor_event = FloorEvent.Type.NONE
	return ok and FloorEvent.enemy_coupon_chance(RunState.floor_event, 0.3) == 0.3

func test_health_inspection() -> bool:
	RunState.floor_event = FloorEvent.Type.HEALTH_INSPECTION
	var room: FloorPlan.Room = first_fight_room()
	room.type = FloorPlan.RoomType.ELITE
	var before: Array = main.get_children()
	director().drop_reward(room, player().global_position + Vector2(400, 400))
	main.get_node("FloorManager").stock_shop(plan().exit_room)
	await render_frames(2)
	var added: Array = main.get_children().filter(func(n): return !before.has(n))
	var hearts: int = added.filter(func(n): return (n is Pickup and n.kind == Pickup.Kind.HEART) or (n is ShopOffer and n.item == null and !n.is_key)).size()
	var items: bool = added.any(func(n): return n is ItemPickup)
	RunState.floor_event = FloorEvent.Type.NONE
	room.type = FloorPlan.RoomType.COMBAT
	return hearts == 0 and items and FloorEvent.has_better_items(FloorEvent.Type.HEALTH_INSPECTION)

func test_grand_opening() -> bool:
	RunState.floor_event = FloorEvent.Type.GRAND_OPENING
	var before: Array = main.get_children()
	main.get_node("FloorManager").stock_shop(plan().exit_room)
	await render_frames(2)
	var offers: Array = main.get_children().filter(func(n): return n is ShopOffer and !before.has(n))
	var free: Array = offers.filter(func(o): return o.get_price() == 0)
	RunState.coupons = 0
	var bought: bool = free.size() == 1 and free[0].item != null and free[0].try_buy(player())
	RunState.floor_event = FloorEvent.Type.NONE
	return bought and player().stash.size() == 1 and RunState.coupons == 0

func test_stocktake() -> bool:
	RunState.floor_event = FloorEvent.Type.STOCKTAKE
	var p := player()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var ui: BackpackUI = flow.backpack_ui
	flow.open_backpack(p)
	await frames(1)
	var starter: InventoryItem = p.backpack.items.filter(func(i): return !i.is_weapon())[0]
	var cell: Vector2i = starter.cell
	ui.cursor = cell
	ui.interact()
	var stuck: bool = ui.held == null and starter.cell == cell and p.backpack.items.has(starter)
	# a new item can still be packed into an empty cell
	var fresh := InventoryItem.create(Catalog.get_item(&"whetstone"))
	ui.held = fresh
	ui.held_origin = Backpack.NO_CELL
	ui.cursor = p.backpack.find_free_spot(fresh)
	ui.interact()
	var packed: bool = p.backpack.items.has(fresh)
	ui.try_close()
	await frames(1)
	RunState.floor_event = FloorEvent.Type.NONE
	return stuck and packed
