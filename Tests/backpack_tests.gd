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
	await run("a new weapon pickup opens the backpack to place it", test_pickup_opens_backpack, true)
	await run("backpack screen places, swaps, merges and sells", test_backpack_ui, true)
	await run("a new item can't be left in hand when closing", test_cant_close_holding, true)
	await run("the last weapon can't be sold", test_keep_one_weapon, true)
	await run("tab opens the backpack and pauses, escape closes it", test_tab_opens, true)
	await run("level-up lets every player pick and place an item", test_level_up_flow, true)
	await run("co-op joiners get a different character and their own backpack", test_coop_characters, true)
	await run("character select shows the starting backpack and saves the pick", test_character_select)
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
	return Catalog.characters.size() == 6

func test_character_unlocks() -> bool:
	var locked: Array = Catalog.characters.filter(func(c): return !c.is_unlocked()).map(func(c): return c.id)
	SaveData.select_character(&"beekeeper")
	var falls_back: bool = Catalog.get_selected_character().id == &"clerk"
	SaveData.unlocked_weapons.append(Global.WeaponType.BEE_GUN)
	var unlocked: bool = Catalog.get_selected_character().id == &"beekeeper"
	return locked == [&"beekeeper", &"fisher", &"hunter"] and falls_back and unlocked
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

func test_pickup_opens_backpack() -> bool:
	var p := player()
	var spawner: WeaponSpawner = main.get_node("WeaponSpawner")
	spawner.emit_pick_up(Global.WeaponType.SNIPER_GUN, p)
	await frames(1)
	var ui := backpack_ui()
	var opened: bool = ui.visible and get_tree().paused and ui.held != null and ui.held.data.weapon_type == Global.WeaponType.SNIPER_GUN
	ui.cursor = p.backpack.find_free_spot(ui.held)
	ui.interact()
	ui.try_close()
	await frames(2)
	var placed: bool = !ui.visible and !get_tree().paused and p.weapon_manager.weapons.size() == 2
	# picking up the same weapon again levels it up without opening anything
	spawner.emit_pick_up(Global.WeaponType.SNIPER_GUN, p)
	var sniper: InventoryItem = p.backpack.get_weapons().filter(func(w): return w.data.weapon_type == Global.WeaponType.SNIPER_GUN)[0]
	return opened and placed and sniper.level == 2 and !ui.visible

func test_backpack_ui() -> bool:
	var p := player()
	var ui := backpack_ui()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	flow.open_backpack(p, item(&"whetstone"))
	await frames(1)
	var weapon: InventoryItem = p.backpack.get_weapons()[0]
	# place the whetstone above the weapon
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
	return placed and boosted and holding_starter and swapped and merged and sold and closed and !get_tree().paused

func test_cant_close_holding() -> bool:
	var p := player()
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var ui := backpack_ui()
	flow.open_backpack(p, item(&"espresso"))
	await frames(1)
	var refused: bool = !ui.try_close() and ui.visible and get_tree().paused
	# items picked up from the backpack go back where they were
	ui.cursor = p.backpack.find_free_spot(ui.held)
	ui.interact()
	var weapon: InventoryItem = p.backpack.get_weapons()[0]
	var cell: Vector2i = weapon.cell
	ui.cursor = cell
	ui.interact()
	var closed: bool = ui.try_close()
	await frames(1)
	return refused and closed and weapon.cell == cell and p.backpack.items.has(weapon) and !get_tree().paused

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

func test_tab_opens() -> bool:
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	Input.parse_input_event(tab)
	await frames(2)
	var opened: bool = backpack_ui().visible and get_tree().paused
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	Input.parse_input_event(escape)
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
