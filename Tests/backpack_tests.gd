extends Node2D
## Headless tests for the backpack rules, characters and the backpack UI. Run with:
## godot --headless --path . res://Tests/backpack_tests.tscn

const MAIN := preload("res://Scenes/Misc/main.tscn")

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
	await run("items can't overlap or stick out, shapes rotate", test_placement)
	await run("adjacent trinkets boost weapons, moving them away stops it", test_adjacency)
	await run("row and column trinkets reach across the backpack", test_row_and_column)
	await run("pet rock only works alone", test_isolated)
	await run("bookend only works in a corner", test_corner)
	await run("glue stick counts every neighbour", test_per_neighbor)
	await run("boombox makes neighbouring trinkets stronger", test_potency)
	await run("rarity scales a trinket's effect", test_rarity)
	await run("duplicates merge: weapons level up, trinkets rank up", test_merge)
	await run("every character starts with their weapon and items side by side", test_characters)
	await run("characters unlock with their weapon", test_character_unlocks)
	await run("player stats come from the backpack and character", test_player_stats, true)
	await run("every weapon in the backpack gets its own node and stats", test_weapon_nodes, true)
	await run("a new weapon pickup waits in found items, a duplicate levels up", test_weapon_pickup_to_stash, true)
	await run("backpack screen packs found items, swaps, merges and sells", test_backpack_ui, true)
	await run("closing with an item in hand keeps it in found items", test_close_holding, true)
	await run("walking over a found item puts it in found items", test_item_pickup, true)
	await run("found items row: full ones sell, cursor moves in and out", test_stash_limits, true)
	await run("elites always drop an item, the treasure room offers more", test_item_sources, true)
	await run("dropped items left behind are collected on the way out", test_leftover_items, true)
	await run("the backpack button opens the backpack and counts found items", test_backpack_button, true)
	await run("big and L-shaped items rotate and reach their neighbours", test_big_shapes)
	await run("every item has an icon, a description and a place in a pool", test_catalog)
	await run("the last weapon can't be sold", test_keep_one_weapon, true)
	await run("swapping out the last weapon and closing keeps it in the backpack", test_keep_one_weapon_on_close, true)
	await run("tab opens the backpack and pauses, escape closes it", test_tab_opens, true)
	await run("level-up lets every player pick and place an item", test_level_up_flow, true)
	await run("co-op joiners get a different character and their own backpack", test_coop_characters, true)
	await run("character select shows the starting backpack and saves the pick", test_character_select)
	await run("stacked cans only work in a full row", test_full_row)
	await run("doorstop only works along the edge", test_edge)
	await run("air freshener counts the empty cells around it", test_per_empty_neighbor)
	await run("three touching set items give the set bonus, apart they don't", test_item_sets)
	await run("a set bonus that's a player stat goes to the player", test_player_set_bonus)
	await run("piggy banks save coupons each room and sell for them", test_piggy_bank, true)
	await run("a fanny pack adds a backpack row instead of taking space", test_fanny_pack, true)
	await run("a fanny pack picked on level-up skips the backpack screen", test_fanny_pack_level_up, true)
	await run("snow globe freezes enemies near a dash, then lets go", test_snow_globe, true)
	await run("smoke alarm makes fresh enemies take more damage", test_smoke_alarm, true)
	await run("fortune cookie adds a treasure choice, rubber duck shows rooms", test_cookie_and_duck, true)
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

func item(id: StringName, rarity: ItemData.Rarity = ItemData.Rarity.COMMON) -> InventoryItem:
	return InventoryItem.create(Catalog.get_item(id), rarity)

func weapon_stats(backpack: Backpack, weapon: InventoryItem) -> WeaponStats:
	return WeaponStats.build(weapon.level, backpack.compute().get_weapon_mods(weapon))

## a 5x4 backpack with a revolver at (0, 1)-(1, 1)
func pack_with_revolver() -> Array:
	var backpack := Backpack.new(5, 4)
	var revolver := item(&"revolver")
	backpack.place(revolver, Vector2i(0, 1))
	return [backpack, revolver]

func player() -> Player:
	return main.get_node("Player")

func backpack_ui() -> BackpackUI:
	return main.get_node("UpgradeOverlay").backpack_ui

#region Rules
func test_placement() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var overlap: bool = backpack.can_place(item(&"whetstone"), Vector2i(1, 1))
	var outside: bool = backpack.can_place(item(&"revolver"), Vector2i(4, 0))
	var copier := item(&"photocopier")
	var tall: bool = copier.get_size() == Vector2i(1, 2) and !backpack.can_place(copier, Vector2i(0, 3))
	copier.rotate()
	var wide: bool = copier.get_size() == Vector2i(2, 1) and backpack.can_place(copier, Vector2i(0, 3))
	return !overlap and !outside and tall and wide and backpack.item_at(Vector2i(1, 1)) == setup[1]

func test_adjacency() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var stone := item(&"whetstone")
	backpack.place(stone, Vector2i(2, 1))
	var boosted: float = weapon_stats(backpack, setup[1]).attack_damage
	backpack.remove(stone)
	backpack.place(stone, Vector2i(4, 3))
	var away: float = weapon_stats(backpack, setup[1]).attack_damage
	# diagonal doesn't count
	backpack.remove(stone)
	backpack.place(stone, Vector2i(2, 2))
	var diagonal: float = weapon_stats(backpack, setup[1]).attack_damage
	return is_equal_approx(boosted, 14.0) and is_equal_approx(away, 10.0) and is_equal_approx(diagonal, 10.0)

func test_row_and_column() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	backpack.place(item(&"extension_cord"), Vector2i(4, 1))
	var row_damage: float = weapon_stats(backpack, setup[1]).attack_damage
	backpack.place(item(&"magnifying_glass"), Vector2i(1, 3))
	var stats := weapon_stats(backpack, setup[1])
	return is_equal_approx(row_damage, 11.0) and is_equal_approx(stats.crit_chance, 0.05) and is_equal_approx(stats.crit_modifier, 2.5)

func test_isolated() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	backpack.place(item(&"pet_rock"), Vector2i(4, 3))
	var alone: float = weapon_stats(backpack, setup[1]).attack_damage
	backpack.place(item(&"whetstone"), Vector2i(3, 3))
	var crowded: float = weapon_stats(backpack, setup[1]).attack_damage
	return is_equal_approx(alone, 13.0) and is_equal_approx(crowded, 10.0)

func test_corner() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var bookend := item(&"bookend")
	backpack.place(bookend, Vector2i(2, 2))
	var middle: int = weapon_stats(backpack, setup[1]).pierce_count
	backpack.remove(bookend)
	backpack.place(bookend, Vector2i(4, 0))
	var corner: int = weapon_stats(backpack, setup[1]).pierce_count
	return middle == 0 and corner == 1

func test_per_neighbor() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	backpack.place(item(&"glue_stick"), Vector2i(2, 1))
	var one: float = weapon_stats(backpack, setup[1]).attack_duration
	backpack.place(item(&"sneakers"), Vector2i(2, 0))
	backpack.place(item(&"sneakers"), Vector2i(2, 2))
	var three: float = weapon_stats(backpack, setup[1]).attack_duration
	return is_equal_approx(one, 0.8 / 1.05) and is_equal_approx(three, 0.8 / 1.15)

func test_potency() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var stone := item(&"whetstone")
	backpack.place(stone, Vector2i(2, 1))
	backpack.place(item(&"boombox"), Vector2i(3, 1))
	var damage: float = weapon_stats(backpack, setup[1]).attack_damage
	return is_equal_approx(backpack.get_potency(stone), 1.5) and is_equal_approx(damage, 16.0)

func test_rarity() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	backpack.place(item(&"lucky_penny", ItemData.Rarity.LEGENDARY), Vector2i(2, 1))
	var text: String = Catalog.get_item(&"lucky_penny").get_description(ItemData.Rarity.LEGENDARY)
	return is_equal_approx(weapon_stats(backpack, setup[1]).crit_chance, 0.2) and text.contains("+20% crit chance")

func test_merge() -> bool:
	var revolver := item(&"revolver")
	revolver.merge(item(&"revolver"))
	var leveled: bool = revolver.level == 2
	for i in 10:
		if revolver.can_merge(item(&"revolver")):
			revolver.merge(item(&"revolver"))
	var capped: bool = revolver.level == InventoryItem.MAX_LEVEL
	var stone := item(&"whetstone")
	var ranks: bool = stone.can_merge(item(&"whetstone")) and !stone.can_merge(item(&"whetstone", ItemData.Rarity.RARE))
	stone.merge(item(&"whetstone"))
	var legendary := item(&"whetstone", ItemData.Rarity.LEGENDARY)
	var different: bool = !stone.can_merge(item(&"espresso"))
	var damage: float = WeaponStats.build(2, StatSum.new()).attack_damage
	return leveled and capped and ranks and stone.rarity == ItemData.Rarity.RARE \
		and !legendary.can_merge(item(&"whetstone", ItemData.Rarity.LEGENDARY)) and different and is_equal_approx(damage, 12.5)

func test_characters() -> bool:
	for character in Catalog.characters:
		var backpack: Backpack = character.create_backpack()
		var weapons: Array[InventoryItem] = backpack.get_weapons()
		if weapons.size() != 1 or weapons[0].data.weapon_type != character.starting_weapon:
			print("    bad weapon: ", character.id)
			return false
		if backpack.items.size() != 1 + character.starting_items.size():
			print("    missing starting items: ", character.id)
			return false
		for item in backpack.items:
			if !item.is_weapon() and !backpack.are_adjacent(item, weapons[0]):
				print("    starting item not next to the weapon: ", character.id)
				return false
		if Vector2i(backpack.width, backpack.height) != character.backpack_size:
			return false
	return Catalog.characters.size() == 9

func test_character_unlocks() -> bool:
	var locked: Array = Catalog.characters.filter(func(c): return !c.is_unlocked()).map(func(c): return c.id)
	SaveData.select_character(&"beekeeper")
	var falls_back: bool = Catalog.get_selected_character().id == &"clerk"
	SaveData.unlocked_weapons.append(Global.WeaponType.BEE_GUN)
	var unlocked: bool = Catalog.get_selected_character().id == &"beekeeper"
	return locked == [&"beekeeper", &"fisher", &"hunter", &"janitor", &"office_temp", &"slacker"] and falls_back and unlocked
#endregion

#region In game
func test_player_stats() -> bool:
	var p := player()
	var base_speed: float = p.stats.move_speed
	var health: HealthComponent = p.hitbox.health_component
	var max_before: int = health.MAX_HEALTH
	health.damage(30)
	p.backpack.auto_place(item(&"sneakers"))
	var faster: bool = is_equal_approx(p.stats.move_speed, base_speed * 1.08)
	p.backpack.auto_place(item(&"lunchbox"))
	var healthier: bool = health.MAX_HEALTH == max_before + 25 and is_equal_approx(health.health, max_before - 30 + 25)
	var lunchbox: InventoryItem = p.backpack.items.filter(func(i): return i.data.id == &"lunchbox")[0]
	p.backpack.remove(lunchbox)
	var back: bool = health.MAX_HEALTH == max_before and health.health <= max_before
	return faster and healthier and back

func test_weapon_nodes() -> bool:
	var p := player()
	var first: Weapon = p.weapon
	var sniper := item(&"sniper")
	# bottom row, away from the starting weapon in the middle row
	p.backpack.place(sniper, Vector2i(0, 3))
	await frames(1)
	var two: bool = p.weapon_manager.weapons.size() == 2 and p.weapon == first \
		and p.weapon_manager.get_weapon(sniper).scene_file_path.contains("sniper")
	var fanned: bool = p.weapon_manager.get_weapon(sniper).position.y != first.position.y
	p.backpack.place(item(&"whetstone"), Vector2i(2, 3))
	var sniper_damage: float = p.weapon_manager.get_weapon(sniper).stats.attack_damage
	var first_damage: float = first.stats.attack_damage
	p.backpack.remove(sniper)
	await frames(1)
	var removed: bool = p.weapon_manager.weapons.size() == 1 and p.weapon == first
	var slot_weapons: int = p.weapon_slot.get_children().filter(func(n): return n is Weapon and !n.is_queued_for_deletion()).size()
	return two and fanned and sniper_damage > first_damage and removed and slot_weapons == 1

func test_weapon_pickup_to_stash() -> bool:
	var p := player()
	var spawner: WeaponSpawner = main.get_node("WeaponSpawner")
	spawner.emit_pick_up(Global.WeaponType.SNIPER_GUN, p)
	await frames(1)
	var stashed: bool = !backpack_ui().visible and !get_tree().paused and p.stash.size() == 1 \
		and p.stash[0].data.weapon_type == Global.WeaponType.SNIPER_GUN
	# picking up a weapon you already carry levels it up on the spot
	var revolver: InventoryItem = p.backpack.get_weapons()[0]
	spawner.emit_pick_up(revolver.data.weapon_type, p)
	return stashed and revolver.level == 2 and p.stash.size() == 1

func test_backpack_ui() -> bool:
	var p := player()
	var ui := backpack_ui()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	p.receive_item(item(&"whetstone"))
	flow.open_backpack(p)
	await frames(1)
	# take the whetstone out of the found items row
	ui.cursor = Vector2i(0, p.backpack.height)
	ui.interact()
	var taken: bool = ui.held != null and ui.held.data.id == &"whetstone" and p.stash.is_empty()
	var weapon: InventoryItem = p.backpack.get_weapons()[0]
	# place it above the weapon
	ui.cursor = weapon.cell + Vector2i.UP
	ui.interact()
	var placed: bool = ui.held == null and p.backpack.item_at(ui.cursor).data.id == &"whetstone"
	var boosted: bool = p.weapon.stats.attack_damage > 10.0 * SaveData.get_damage_multiplier() + 0.1
	# pick the starting trinket up and drop it on the whetstone: swap
	var starter: InventoryItem = p.backpack.items.filter(func(i): return i.data.id == &"price_tag")[0]
	ui.cursor = starter.cell
	ui.interact()
	var holding_starter: bool = ui.held == starter
	ui.cursor = p.backpack.items.filter(func(i): return i.data.id == &"whetstone")[0].cell
	ui.interact()
	var swapped: bool = ui.held != null and ui.held.data.id == &"whetstone"
	# put it down, then drop a second whetstone onto it to merge
	ui.cursor = p.backpack.find_free_spot(ui.held)
	ui.interact()
	var stone: InventoryItem = p.backpack.items.filter(func(i): return i.data.id == &"whetstone")[0]
	ui.held = item(&"whetstone")
	ui.held_origin = Backpack.NO_CELL
	ui.cursor = stone.cell
	ui.interact()
	var merged: bool = ui.held == null and stone.rarity == ItemData.Rarity.RARE
	# sell it
	ui.cursor = stone.cell
	ui.interact()
	var coupons_before: int = RunState.coupons
	ui.sell_held()
	var sold: bool = RunState.coupons == coupons_before + InventoryItem.SELL_VALUE[ItemData.Rarity.RARE] and !p.backpack.items.has(stone)
	var closed: bool = ui.try_close()
	await frames(1)
	return taken and placed and boosted and holding_starter and swapped and merged and sold and closed and !get_tree().paused

func test_close_holding() -> bool:
	var p := player()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var ui := backpack_ui()
	# a level-up item you don't place ends up in found items
	ui.open(p, item(&"espresso"))
	var closed_new: bool = ui.try_close() and p.stash.size() == 1 and p.stash[0].data.id == &"espresso"
	# items picked up from the backpack go back where they were
	flow.open_backpack(p)
	await frames(1)
	var weapon: InventoryItem = p.backpack.get_weapons()[0]
	var cell: Vector2i = weapon.cell
	ui.cursor = cell
	ui.interact()
	var closed: bool = ui.try_close()
	await frames(1)
	# with found items full, a new item has to be placed or sold first
	for i in Player.STASH_SIZE - 1:
		p.add_to_stash(item(&"sneakers"))
	ui.open(p, item(&"push_pin"))
	var refused: bool = !ui.try_close() and ui.visible
	ui.sell_held()
	ui.try_close()
	return closed_new and closed and weapon.cell == cell and p.backpack.items.has(weapon) and refused and !ui.visible

func test_keep_one_weapon() -> bool:
	var p := player()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var ui := backpack_ui()
	flow.open_backpack(p)
	await frames(1)
	ui.cursor = p.backpack.get_weapons()[0].cell
	ui.interact()
	ui.sell_held()
	var kept: bool = ui.held != null and ui.held.is_weapon()
	ui.try_close()
	await frames(1)
	return kept and p.backpack.get_weapons().size() == 1 and p.weapon != null

func test_item_pickup() -> bool:
	var p := player()
	var found := ItemPickup.create(item(&"hot_sauce", ItemData.Rarity.RARE))
	main.add_child(found)
	found.global_position = p.global_position + Vector2(40, 0)
	await frames(15)
	var waits: bool = is_instance_valid(found) and p.stash.is_empty()
	found.global_position = p.global_position
	await frames(3)
	return waits and !is_instance_valid(found) and p.stash.size() == 1 and p.stash[0].rarity == ItemData.Rarity.RARE

func test_stash_limits() -> bool:
	var p := player()
	for i in Player.STASH_SIZE:
		p.receive_item(item(&"calculator"))
	var coupons: int = RunState.coupons
	p.receive_item(item(&"calculator"))
	var sold: bool = p.stash.size() == Player.STASH_SIZE and RunState.coupons == coupons + InventoryItem.SELL_VALUE[ItemData.Rarity.COMMON]
	var ui := backpack_ui()
	main.get_node("UpgradeOverlay").open_backpack(p)
	await frames(1)
	ui.cursor = Vector2i(p.backpack.width - 1, p.backpack.height - 1)
	ui.move_cursor(Vector2i.DOWN)
	var in_row: bool = ui.cursor == Vector2i(p.backpack.width - 1, p.backpack.height)
	for i in 10:
		ui.move_cursor(Vector2i.RIGHT)
	var at_end: bool = ui.cursor.x == Player.STASH_SIZE - 1
	ui.move_cursor(Vector2i.UP)
	var back_up: bool = ui.cursor == Vector2i(p.backpack.width - 1, p.backpack.height - 1)
	# found items show their info too
	ui.cursor = Vector2i(0, p.backpack.height)
	ui.refresh()
	var info: bool = ui.name_label.text == "CALCULATOR"
	ui.try_close()
	await frames(1)
	return sold and in_row and at_end and back_up and info

func test_item_sources() -> bool:
	var floor_items: int = main.get_children().filter(func(n): return n is ItemPickup).size()
	var hook: ExperienceHook = main.get_node("ExperienceHook")
	hook.item_drop_chance = 0.0
	var b: Enemy = load("res://Scenes/Entities/Enemies/blob.tscn").instantiate()
	main.get_node("EnemySpawner").enemy_spawned.emit(b)
	main.add_child(b)
	b.global_position = player().global_position + Vector2(300, 300)
	b.is_elite = true
	await frames(1)
	b.die()
	await frames(3)
	var after: int = main.get_children().filter(func(n): return n is ItemPickup).size()
	return floor_items == main.get_node("FloorManager").treasure_choices and after == floor_items + 1

func test_leftover_items() -> bool:
	var p := player()
	var floors: FloorManager = main.get_node("FloorManager")
	# an enemy drop left on the floor comes with you, the treasure you didn't pick stays
	var dropped := ItemPickup.create(item(&"receipt"))
	main.add_child(dropped)
	dropped.global_position = p.global_position + Vector2(900, 900)
	floors.next_floor()
	await frames(5)
	var fresh: int = main.get_children().filter(func(n): return n is ItemPickup and !n.is_queued_for_deletion()).size()
	return p.stash.size() == 1 and p.stash[0].data.id == &"receipt" and fresh == floors.treasure_choices

func test_backpack_button() -> bool:
	var p := player()
	var ui: GameUI = main.get_node("UIOverlay/GameUI")
	p.receive_item(item(&"receipt"))
	p.receive_item(item(&"battery"))
	ui.update_backpack_button()
	var counted: bool = ui.backpack_button.text.ends_with("+2")
	ui.backpack_button.pressed.emit()
	await frames(1)
	var opened: bool = backpack_ui().visible and get_tree().paused and backpack_ui().player == p
	backpack_ui().try_close()
	await frames(1)
	return counted and opened and !get_tree().paused and ui.backpack_button.focus_mode == Control.FOCUS_NONE

func test_big_shapes() -> bool:
	var backpack := Backpack.new(5, 4)
	var revolver := item(&"revolver")
	backpack.place(revolver, Vector2i(0, 0))
	var cart := item(&"shopping_cart")
	# a 2x2 under the revolver touches both of its cells
	backpack.place(cart, Vector2i(0, 1))
	var cart_damage: float = weapon_stats(backpack, revolver).attack_damage
	var scanner := item(&"barcode_scanner")
	var l_cells: bool = scanner.get_cells(Vector2i.ZERO) == [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	scanner.rotate()
	var turned: Array[Vector2i] = scanner.get_cells(Vector2i.ZERO)
	turned.sort()
	var l_turned: bool = turned == [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]
	var receipt := item(&"receipt")
	receipt.rotate()
	var tall: bool = receipt.get_size() == Vector2i(1, 3) and backpack.can_place(receipt, Vector2i(4, 1)) \
		and !backpack.can_place(receipt, Vector2i(4, 2))
	return is_equal_approx(cart_damage, 11.5) and l_cells and l_turned and tall

func test_catalog() -> bool:
	for id in Catalog.items:
		var data: ItemData = Catalog.items[id]
		if data.texture == null or (!data.is_weapon() and data.get_description().count("\n") < 1):
			print("    incomplete item: ", id)
			return false
	var ticket: ItemData = Catalog.get_item(&"golden_ticket")
	var found_only: bool = !Catalog.offer_pool.has(ticket) and Catalog.found_pool.has(ticket)
	var no_weapons: bool = Catalog.found_pool.all(func(d): return !d.is_weapon())
	var elite_rolls: Array = range(200).map(func(_i): return Catalog.roll_found(true).rarity)
	var better: bool = elite_rolls.count(ItemData.Rarity.COMMON) < 160
	return Catalog.items.size() == 51 and found_only and no_weapons and better

func test_keep_one_weapon_on_close() -> bool:
	var p := player()
	var ui := backpack_ui()
	main.get_node("UpgradeOverlay").open_backpack(p)
	await frames(1)
	var starter: InventoryItem = p.backpack.items.filter(func(i): return !i.is_weapon())[0]
	ui.cursor = starter.cell
	ui.interact()
	ui.cursor = p.backpack.get_weapons()[0].cell
	ui.interact()
	var holding_weapon: bool = ui.held != null and ui.held.is_weapon()
	var closed: bool = ui.try_close()
	await frames(1)
	return holding_weapon and closed and p.backpack.get_weapons().size() == 1 and p.stash.is_empty() and p.weapon != null

func test_tab_opens() -> bool:
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	Input.parse_input_event(tab)
	Input.flush_buffered_events()
	await frames(2)
	var opened: bool = backpack_ui().visible and get_tree().paused
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
	Input.flush_buffered_events()
	await frames(2)
	return opened and !backpack_ui().visible and !get_tree().paused

func test_level_up_flow() -> bool:
	var coop: CoopManager = main.get_node("CoopManager")
	var p2: Player = coop.join(0)
	await frames(2)
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var ui := backpack_ui()
	flow._on_experience_hook_lvl_up()
	var p1_cards: bool = flow.visible and get_tree().paused and flow.header_label.text.contains("P1")
	var card: UpgradeSelectionUIContainer = flow.get_cards()[0]
	var offered: InventoryItem = card.item
	card.choose()
	var p1_backpack: bool = ui.visible and ui.player == player() and ui.held == offered
	ui.cursor = player().backpack.find_free_spot(ui.held)
	ui.interact()
	ui.try_close()
	await frames(1)
	var p2_cards: bool = flow.visible and get_tree().paused and flow.header_label.text.contains("P2")
	flow.get_cards()[1].choose()
	var p2_backpack: bool = ui.visible and ui.player == p2
	ui.cursor = p2.backpack.find_free_spot(ui.held)
	ui.interact()
	ui.try_close()
	await frames(1)
	return p1_cards and p1_backpack and player().backpack.items.has(offered) and p2_cards and p2_backpack \
		and !flow.visible and !get_tree().paused and p2.backpack.items.size() == 3

func test_coop_characters() -> bool:
	var coop: CoopManager = main.get_node("CoopManager")
	var p2: Player = coop.join(0)
	await frames(2)
	var different: bool = p2.character != player().character and p2.backpack != player().backpack
	var own_stats: bool = p2.stats != player().stats
	p2.backpack.auto_place(item(&"sneakers"))
	var separate: bool = p2.stats.move_speed > player().stats.move_speed
	return different and own_stats and separate and p2.weapon != null
#endregion

func test_character_select() -> bool:
	var select: CharacterSelect = load("res://Scenes/Menu/character_select.tscn").instantiate()
	add_child(select)
	await frames(1)
	var student: CharacterData = Catalog.get_character(&"student")
	select.buttons[student].grab_focus()
	await frames(1)
	var shows_student: bool = select.shown == student and select.grid.backpack.width == 6 \
		and select.grid.backpack.items.any(func(i): return i.data.id == &"espresso")
	var hunter: CharacterData = Catalog.get_character(&"hunter")
	select.buttons[hunter].grab_focus()
	await frames(1)
	var locked: bool = select.name_label.text == "???" and select.description_label.text.contains("SNIPER")
	# pressing a locked character does nothing
	select.start_run(hunter)
	var not_saved: bool = SaveData.selected_character == &"clerk"
	SaveData.select_character(&"gardener")
	var saved: bool = Catalog.get_selected_character().id == &"gardener"
	select.queue_free()
	return shows_student and locked and not_saved and saved

func test_full_row() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var base: float = weapon_stats(backpack, setup[1]).attack_duration
	var cans := item(&"stacked_cans")
	# revolver (2 cells) + cans (3 cells) fill row 1
	backpack.place(cans, Vector2i(2, 1))
	var full: float = weapon_stats(backpack, setup[1]).attack_duration
	backpack.remove(cans)
	backpack.place(cans, Vector2i(0, 2))
	var not_full: float = weapon_stats(backpack, setup[1]).attack_duration
	return full < base and is_equal_approx(not_full, base) and backpack.get_condition_factor(cans) == 0.0

func test_edge() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var stop := item(&"doorstop")
	backpack.place(stop, Vector2i(2, 1))
	var middle: float = weapon_stats(backpack, setup[1]).attack_damage
	backpack.remove(stop)
	backpack.place(stop, Vector2i(4, 2))
	var edge: float = weapon_stats(backpack, setup[1]).attack_damage
	return is_equal_approx(middle, 10.0) and is_equal_approx(edge, 11.5)

func test_per_empty_neighbor() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var freshener := item(&"air_freshener")
	# middle of an empty area: 4 empty cells around it
	backpack.place(freshener, Vector2i(3, 2))
	var open: float = backpack.get_condition_factor(freshener)
	var open_damage: float = weapon_stats(backpack, setup[1]).attack_damage
	backpack.place(item(&"whetstone"), Vector2i(4, 2))
	var crowded: float = backpack.get_condition_factor(freshener)
	return open == 4.0 and is_equal_approx(open_damage, 12.0) and crowded == 3.0

func test_item_sets() -> bool:
	var setup: Array = pack_with_revolver()
	var backpack: Backpack = setup[0]
	var base: float = weapon_stats(backpack, setup[1]).attack_damage
	# three office supplies apart: no bonus
	backpack.place(item(&"calculator"), Vector2i(4, 0))
	backpack.place(item(&"push_pin"), Vector2i(4, 3))
	var apart_item := item(&"rubber_band")
	backpack.place(apart_item, Vector2i(2, 3))
	var apart: bool = backpack.get_set_count(&"office") == 1 and !backpack.get_active_sets().has(&"office")
	# move them into a touching chain
	backpack.remove(apart_item)
	backpack.place(apart_item, Vector2i(4, 2))
	var two: bool = backpack.get_set_count(&"office") == 2
	var glue := item(&"glue_stick")
	backpack.place(glue, Vector2i(4, 1))
	var chained: bool = backpack.get_set_count(&"office") == 4 and backpack.get_active_sets().has(&"office")
	# the bonus is +20% damage on every weapon, on top of the items' own effects
	var with_set: WeaponStats = weapon_stats(backpack, setup[1])
	backpack.remove(glue)
	var without: WeaponStats = weapon_stats(backpack, setup[1])
	var described: bool = Catalog.get_item(&"calculator").get_description().contains("Office Supplies set")
	return apart and two and chained and with_set.attack_damage > without.attack_damage and described and base > 0.0

func test_player_set_bonus() -> bool:
	var backpack := Backpack.new(5, 4)
	backpack.place(item(&"espresso"), Vector2i(0, 0))
	backpack.place(item(&"hot_sauce"), Vector2i(1, 0))
	var before: float = backpack.compute().player_mods.get_flat(StatModifier.Stat.MAX_HEALTH)
	backpack.place(item(&"fridge_magnet"), Vector2i(2, 0))
	var after: float = backpack.compute().player_mods.get_flat(StatModifier.Stat.MAX_HEALTH)
	return is_equal_approx(after - before, 25.0)

func test_piggy_bank() -> bool:
	var p := player()
	var director: RoomDirector = main.get_node("RoomDirector")
	var piggy := item(&"piggy_bank")
	var spot: Vector2i = p.backpack.find_free_spot(piggy)
	p.backpack.place(piggy, spot)
	var empty_value: int = piggy.get_sell_value()
	var rooms: Array = director.plan.rooms.filter(func(r): return r.is_fight())
	director.clear_room(rooms[0])
	director.clear_room(rooms[1])
	var saved: bool = piggy.stored_coupons == 2 * RoomDirector.PIGGY_BANK_PER_ROOM
	var worth: bool = piggy.get_sell_value() == empty_value + piggy.stored_coupons
	# merging two keeps both savings
	var other := item(&"piggy_bank")
	other.stored_coupons = 3
	piggy.merge(other)
	return saved and worth and piggy.stored_coupons == 2 * RoomDirector.PIGGY_BANK_PER_ROOM + 3

func test_fanny_pack() -> bool:
	var p := player()
	var rows: int = p.backpack.height
	p.receive_item(item(&"fanny_pack"))
	var grew: bool = p.backpack.height == rows + 1 and p.stash.is_empty() \
		and !p.backpack.items.any(func(i): return i.data.id == &"fanny_pack")
	# the new row can be used
	var whetstone := item(&"whetstone")
	var fits: bool = p.backpack.place(whetstone, Vector2i(0, rows))
	# only so many; extras turn into coupons
	for i in 5:
		p.receive_item(item(&"fanny_pack"))
	var capped: bool = p.backpack.height == p.backpack.get_max_height() and RunState.coupons > 0
	return grew and fits and capped

func test_fanny_pack_level_up() -> bool:
	var p := player()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var rows: int = p.backpack.height
	flow._on_experience_hook_lvl_up()
	await frames(2)
	flow._on_card_chosen(item(&"fanny_pack"))
	await frames(2)
	var ui: BackpackUI = main.get_node("UpgradeOverlay").backpack_ui
	return p.backpack.height == rows + 1 and !ui.visible and !get_tree().paused

func test_snow_globe() -> bool:
	var p := player()
	p.backpack.place(item(&"snow_globe"), p.backpack.find_free_spot(item(&"snow_globe")))
	var near: Enemy = load("res://Scenes/Entities/Enemies/blob.tscn").instantiate()
	var far: Enemy = load("res://Scenes/Entities/Enemies/blob.tscn").instantiate()
	for pair in [[near, Vector2(30, 0)], [far, Vector2(200, 0)]]:
		main.add_child(pair[0])
		pair[0].global_position = p.global_position + pair[1]
		EnemyStore.enemies[pair[0]] = pair[0].global_position
	p.dash(Vector2.LEFT)
	await frames(2)
	var frozen: bool = near.is_frozen and !near.is_physics_processing() and !far.is_frozen
	await get_tree().create_timer(Player.SNOW_GLOBE_TIME + 0.2).timeout
	return frozen and !near.is_frozen and near.is_physics_processing()

func test_smoke_alarm() -> bool:
	var p := player()
	var fresh: Enemy = load("res://Scenes/Entities/Enemies/blob.tscn").instantiate()
	main.add_child(fresh)
	fresh.global_position = p.global_position + Vector2(400, 400)
	var hitbox: HitboxComponent = fresh.get_node("HitboxComponent")
	var attack: Attack = load("res://Scenes/Attacks/ninja_star_attack.tscn").instantiate()
	attack.set_crit_chance(0.0)
	main.add_child(attack)
	attack.global_position = p.global_position + Vector2(-400, -400)
	var health: HealthComponent = hitbox.health_component
	var start: float = health.health
	hitbox.take_damage(attack)
	var normal: float = start - health.health
	p.backpack.place(item(&"smoke_alarm"), p.backpack.find_free_spot(item(&"smoke_alarm")))
	start = health.health
	hitbox.invincible = false
	hitbox.take_damage(attack)
	var alarmed: float = start - health.health
	# once it's been around a while, back to normal
	fresh.spawned_msec -= 2000
	start = health.health
	hitbox.take_damage(attack)
	var later: float = start - health.health
	attack.queue_free()
	# damage is rounded to whole numbers
	return normal > 0.0 and is_equal_approx(alarmed, roundf(normal * HitboxComponent.SMOKE_ALARM_BONUS)) and is_equal_approx(later, normal)

func test_cookie_and_duck() -> bool:
	var p := player()
	var floors: FloorManager = main.get_node("FloorManager")
	var director: RoomDirector = main.get_node("RoomDirector")
	var minimap: Minimap = main.find_children("*", "", true, false).filter(func(n): return n is Minimap).front()
	minimap.visited.clear()
	var rooms: Array = director.plan.rooms.filter(func(r): return Minimap.DUCK_ROOMS.has(r.type))
	var hidden: bool = rooms.all(func(r): return !minimap.is_known(r) or r.links.has(director.plan.start_room.id))
	p.backpack.place(item(&"rubber_duck"), p.backpack.find_free_spot(item(&"rubber_duck")))
	var shown: bool = rooms.all(func(r): return minimap.is_known(r))
	p.backpack.place(item(&"fortune_cookie"), p.backpack.find_free_spot(item(&"fortune_cookie")))
	var before: Array = main.get_children().filter(func(n): return n is ItemPickup)
	# a room away from the player, who would pick up the middle one
	floors.stock_treasure(director.plan.exit_room)
	await frames(2)
	var added: int = main.get_children().filter(func(n): return n is ItemPickup and !before.has(n)).size()
	return hidden and shown and added == floors.treasure_choices + 1
