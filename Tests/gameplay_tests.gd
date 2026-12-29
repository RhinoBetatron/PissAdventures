extends Node2D
## Headless integration tests that run against the real main scene. Run with:
## godot --headless --path . res://Tests/gameplay_tests.tscn

const MAIN := preload("res://Scenes/Misc/main.tscn")
const BLOB := preload("res://Scenes/Entities/Enemies/blob.tscn")
const NINJA := preload("res://Scenes/Attacks/ninja_star_attack.tscn")
const ENEMY_PROJ := preload("res://Scenes/Attacks/EnemyAttacks/enemy_projectile_attack.tscn")
const PLAYER := preload("res://Scenes/Entities/player.tscn")
const PENCIL_PICKUP := preload("res://Scenes/Weapons/PencilWeapon/pencil_weapon_pickup.tscn")
const SNIPER_PICKUP := preload("res://Scenes/Weapons/SniperWeapon/sniper_weapon_pick_up.tscn")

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
	await run("dash moves fast, is intangible, then cools down", test_dash)
	await run("projectile hits knock enemies back", test_knockback)
	await run("player damage shakes the screen", test_player_damage_shake)
	await run("second player registers alongside the first", test_second_player_registers)
	await run("enemies chase the nearest player", test_enemies_chase_nearest)
	await run("enemies ignore dead players", test_dead_players_ignored)
	await run("weapon pickup goes to the player who touched it", test_pickup_goes_to_toucher)
	await run("gamepad controller moves and aims from its own sticks", test_gamepad_controller)
	await run("buy one get one fires a free volley every 7th shot", test_bogo)
	await run("picking up your own weapon levels it up", test_weapon_level_up)
	await run("level-up cards show the item's rarity and effect", test_rarity_multiplier)
	await run("rerolls are limited and re-roll the cards", test_reroll)
	await run("killed enemies drop xp gems that fly to the player", test_xp_gem)
	await run("coupons are collected into the run", test_coupon_pickup)
	await run("coupons buy rerolls once free ones are gone", test_coupon_reroll)
	await run("clearing the exit room opens the portal there", test_portal_opens)
	await run("entering the portal starts a fresh, harder floor", test_next_floor)
	await run("elites drop guaranteed coupons", test_elite_coupons)
	await run("elite chance grows with each floor", test_elite_chance)
	await run("pressing START on a gamepad joins a new coloured player", test_join)
	await run("a player with teammates alive goes down and can be revived", test_downed_revive)
	await run("the run ends only when the whole team is down", test_team_wipe)
	await run("solo death still shows the game over screen", test_solo_death)
	await run("camera frames the whole group", test_coop_camera)
	await run("tether stops players walking away from the group", test_tether)
	await run("enemy health scales with player count", test_health_scaling)
	await run("next floor spawns the group together", test_group_spawn)
	await run("a team wipe banks coupons and shows them", test_banking)
	await run("buffs cost more each rank and stop at max", test_buy_buffs)
	await run("only unlocked weapons drop, unlocks add to the pool", test_weapon_unlocks)
	await run("permanent buffs apply to new players and stats", test_buffs_apply)
	await run("debt levels unlock at floor 4 and make enemies tougher", test_debt)
	await run("meta progress survives a save and load", test_persistence)
	await run("pawn shop buttons buy things and refresh", test_pawn_shop)
	await run("every sound and track the game asks for exists", test_sounds_exist)
	await run("music follows the act, the boss fight and its end", test_music_follows_floor)
	await run("the same sound can't restart within a few frames", test_sound_repeat_limit)
	await run("volume settings save and reach the audio buses", test_volume_settings)
	await run("each act has its own tiles, music and enemy mix", test_biomes)
	await run("enemies come from the act's mix, and floor 1 has no shooters", test_biome_enemy_pool)
	await run("roombas hoover up pickups and spill them when killed", test_roomba)
	await run("raccoons steal coupons and pay back double if caught", test_raccoon_caught)
	await run("a raccoon that gets away keeps the coupons and gives nothing", test_raccoon_escapes)
	await run("runaway carts wind up, charge hard and crash into walls", test_runaway_cart)
	await run("every weapon has a scene, pickup, item, name and price", test_weapon_registry)
	await run("the leaf blower blows a cone of short gusts that shove hard", test_leaf_blower)
	await run("the stapler fires bursts, and staples pin enemies but not bosses", test_stapler)
	await run("the frisbee hits on the way out and back, then is caught", test_frisbee)
	await run("a daily run has the same seed and character for everyone that day", test_daily_run)
	await run("a daily run ignores debt and records the day's best floor", test_daily_results)
	await run("each debt level adds its rule", test_debt_rules)
	await run("the codex remembers items and enemies met, across saves", test_codex_marks)
	await run("the codex screen lists everything and counts what's been seen", test_codex_screen)
	await run("the main menu's daily and codex buttons only do their own thing", test_main_menu_buttons)
	await run("thrifty elites drop triple coupons", test_thrifty_elite)
	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func run(name: String, test: Callable) -> void:
	Global.reset()
	SaveData.wipe()
	main = MAIN.instantiate()
	add_child(main)
	# wait for level generation and the player to be placed
	await frames(5)
	var ok: bool = await test.call()
	print(("  ok   " if ok else "  FAIL ") + name)
	if !ok: failures += 1
	main.queue_free()
	get_tree().paused = false
	await frames(3)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func player() -> Player:
	return main.get_node("Player")

func test_dash() -> bool:
	var p := player()
	p.try_dash()
	await frames(2)
	var during: bool = p.is_dashing and !p.hitbox.can_take_damage() and is_equal_approx(p.velocity.length(), p.dash_speed)
	await frames(15)
	var after: bool = !p.is_dashing and p.hitbox.can_take_damage() and !p.is_dash_ready
	p.try_dash()
	var blocked: bool = !p.is_dashing
	await get_tree().create_timer(p.dash_cooldown).timeout
	return during and after and blocked and p.is_dash_ready

## world position of the left end of a horizontal run of floor tiles, so tests
## don't depend on where the random level put walls
func find_open_row(length: int) -> Vector2:
	var generator: LevelGenerator = main.get_node("LevelGenerator")
	for coord: Vector2i in generator.map:
		var open: bool = true
		for dy in [-1, 0, 1]:
			for dx in length:
				if !generator.map_lookup.has(coord + Vector2i(dx, dy)):
					open = false
		if open:
			return Vector2(coord) * 16 + Vector2(8, 8)
	return Vector2.ZERO

func test_knockback() -> bool:
	var b: Enemy = BLOB.instantiate()
	main.add_child(b)
	var open: Vector2 = find_open_row(5)
	b.global_position = open + Vector2(64, 0)
	b.get_node("StateMachine").process_mode = Node.PROCESS_MODE_DISABLED
	await frames(2)
	var star: RangedAttack = NINJA.instantiate()
	star.global_position = open + Vector2(16, -3)
	main.add_child(star)
	var start_x: float = b.global_position.x
	await frames(20)
	return b.global_position.x > start_x + 0.5

func test_player_damage_shake() -> bool:
	var p := player()
	GameFeel.trauma = 0.0
	var shot: RangedAttack = ENEMY_PROJ.instantiate()
	shot.global_position = p.hitbox.global_position + Vector2(-20, 0)
	main.add_child(shot)
	await frames(20)
	return GameFeel.trauma > 0.0 and p.get_node("HealthComponent").health < 100

## adds a second real player using gamepad 0, placed at `position`
func add_second_player(position: Vector2) -> Player:
	var controller := PlayerController.new()
	controller.device = 0
	main.add_child(controller)
	var p2: Player = PLAYER.instantiate()
	p2.controller = controller
	p2.spawn_positions = main.get_node("SpawnPositions")
	p2.character = Catalog.get_character(&"clerk")
	main.add_child(p2)
	p2.global_position = position
	await frames(3)
	return p2

func test_second_player_registers() -> bool:
	var p2 := await add_second_player(player().global_position)
	return PlayerRegistry.players.size() == 2 and PlayerRegistry.players.has(p2) and p2.weapon is RevolverWeapon

func test_enemies_chase_nearest() -> bool:
	var open: Vector2 = find_open_row(6)
	# move player 1 far away, put player 2 near the enemy
	player().global_position = open + Vector2(2000, 2000)
	var p2 := await add_second_player(open + Vector2(80, 0))
	var b: Enemy = BLOB.instantiate()
	main.add_child(b)
	b.global_position = open + Vector2(20, 0)
	await frames(30)
	return b.get_node("StateMachine").current_state is FollowState and b.velocity.x > 0.0 and PlayerRegistry.get_nearest_player(b.global_position) == p2

func test_dead_players_ignored() -> bool:
	var p := player()
	p.alive = false
	var none: bool = PlayerRegistry.get_nearest_player(p.global_position) == null
	var p2 := await add_second_player(p.global_position + Vector2(5000, 0))
	return none and PlayerRegistry.get_nearest_player(p.global_position) == p2

func test_pickup_goes_to_toucher() -> bool:
	var p := player()
	var p2 := await add_second_player(p.global_position + Vector2(300, 0))
	var pickup: WeaponPickup = SNIPER_PICKUP.instantiate()
	pickup.weapon_pick_up.connect(main.get_node("WeaponSpawner").emit_pick_up)
	main.add_child(pickup)
	pickup.global_position = p2.hitbox.global_position
	await frames(10)
	# the sniper waits in p2's found items, ready to pack
	var to_p2: bool = p2.stash.size() == 1 and p2.stash[0].data.weapon_type == Global.WeaponType.SNIPER_GUN
	return to_p2 and p.stash.is_empty() and !is_instance_valid(pickup)

func test_gamepad_controller() -> bool:
	var controller := PlayerController.new()
	controller.device = 0
	add_child(controller)
	var events := [[JOY_AXIS_LEFT_X, -1.0], [JOY_AXIS_RIGHT_Y, 1.0]]
	for e in events:
		var motion := InputEventJoypadMotion.new()
		motion.device = 0
		motion.axis = e[0]
		motion.axis_value = e[1]
		Input.parse_input_event(motion)
	# apply the fake stick input now rather than on the next rendered frame
	Input.flush_buffered_events()
	await frames(2)
	var move: Vector2 = controller.get_direction()
	var aim: Vector2 = controller.get_aim_direction(Vector2.ZERO, Vector2(999, 999))
	# the keyboard player must not react to gamepad 0's sticks
	var keyboard := PlayerController.new()
	add_child(keyboard)
	var keyboard_move: Vector2 = keyboard.get_direction()
	var dash := InputEventJoypadButton.new()
	dash.device = 0
	dash.button_index = JOY_BUTTON_A
	dash.pressed = true
	var ok: bool = move.is_equal_approx(Vector2.LEFT) and aim.is_equal_approx(Vector2.DOWN) \
		and keyboard_move == Vector2.ZERO and controller.is_dash_event(dash) and !keyboard.is_dash_event(dash)
	for e in events:
		var reset := InputEventJoypadMotion.new()
		reset.device = 0
		reset.axis = e[0]
		reset.axis_value = 0.0
		Input.parse_input_event(reset)
	Input.flush_buffered_events()
	controller.queue_free()
	keyboard.queue_free()
	return ok

func count_player_attacks() -> int:
	return main.get_children().filter(func(n): return n is Attack and n.is_player_attack).size()

func test_bogo() -> bool:
	var p := player()
	p.active = false
	var stats := WeaponStats.new()
	stats.bogo_stacks = 1
	# count attacks as they spawn, some may hit a wall and vanish immediately
	var spawned := [0]
	var counter := func(node: Node): if node is Attack and node.is_player_attack: spawned[0] += 1
	main.child_entered_tree.connect(counter)
	for i in 7:
		p.weapon.spawn_attack(stats)
	main.child_entered_tree.disconnect(counter)
	return stats.get_bogo_interval() == 7 and spawned[0] == 8

func test_weapon_level_up() -> bool:
	var p := player()
	var weapon := p.weapon
	var data: ItemData = p.backpack.get_weapons()[0].data
	p.receive_item(InventoryItem.create(data))
	await frames(2)
	var same_weapon: bool = p.weapon == weapon and weapon.stats.level == 2
	for i in 10:
		p.receive_item(InventoryItem.create(data))
	return same_weapon and weapon.stats.level == InventoryItem.MAX_LEVEL

func test_rarity_multiplier() -> bool:
	var card: UpgradeSelectionUIContainer = main.get_node("UpgradeOverlay/Control/ColorRect/UpgradeContainer/Content1")
	card.show_item(InventoryItem.create(Catalog.get_item(&"lucky_penny"), ItemData.Rarity.LEGENDARY))
	return card.description.get_parsed_text().contains("+20% crit chance") \
		and card.upgrade_name.get_parsed_text() == "LEGENDARY LUCKY PENNY" and card.color == ItemData.RARITY_COLOR[ItemData.Rarity.LEGENDARY]

func test_reroll() -> bool:
	var ui: UpgradeUI = main.get_node("UpgradeOverlay")
	var rolls := [0]
	ui.on_pause.connect(func(): rolls[0] += 1)
	ui._on_experience_hook_lvl_up()
	for i in 5:
		ui.reroll()
	var ok: bool = rolls[0] == 1 + ui.rerolls_per_run and ui.rerolls_left == 0 and ui.reroll_button.disabled
	await finish_level_up(ui)
	return ok and !get_tree().paused

## picks the first card and places it, closing the level-up
func finish_level_up(ui: UpgradeUI) -> void:
	ui.get_cards()[0].choose()
	var backpack: BackpackUI = ui.backpack_ui
	backpack.cursor = backpack.backpack.find_free_spot(backpack.held)
	backpack.interact()
	backpack.try_close()
	await frames(1)

func test_xp_gem() -> bool:
	var hook: ExperienceHook = main.get_node("ExperienceHook")
	var p := player()
	var b: Enemy = BLOB.instantiate()
	main.get_node("EnemySpawner").enemy_spawned.emit(b)
	main.add_child(b)
	b.global_position = p.global_position + Vector2(20, 0)
	await frames(1)
	var before: int = hook.real_exp
	var xp: int = b.experience
	b.die()
	await frames(2)
	var gem_dropped: bool = main.get_children().any(func(n): return n is Pickup and n.kind == Pickup.Kind.EXPERIENCE)
	var instant: bool = hook.real_exp != before
	await frames(60)
	return gem_dropped and !instant and hook.real_exp == before + xp

func test_coupon_pickup() -> bool:
	var p := player()
	var coupon := Pickup.create(Pickup.Kind.COUPON, 3, RunState.add_coupons)
	main.add_child(coupon)
	coupon.global_position = p.global_position + Vector2(25, 0)
	await frames(60)
	return RunState.coupons == 3 and !is_instance_valid(coupon)

func test_coupon_reroll() -> bool:
	var ui: UpgradeUI = main.get_node("UpgradeOverlay")
	var rolls := [0]
	ui.on_pause.connect(func(): rolls[0] += 1)
	ui._on_experience_hook_lvl_up()
	ui.rerolls_left = 0
	RunState.add_coupons(12)
	ui.reroll()
	var bought: bool = rolls[0] == 2 and RunState.coupons == 2 and ui.reroll_cost == 15
	ui.reroll()
	var refused: bool = rolls[0] == 2 and RunState.coupons == 2
	await finish_level_up(ui)
	return bought and refused

func test_portal_opens() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var director: RoomDirector = main.get_node("RoomDirector")
	var plan: FloorPlan = director.plan
	var opened := [false]
	floors.portal_opened.connect(func(_p): opened[0] = true)
	# clearing any other room does nothing for the portal
	var other: FloorPlan.Room = plan.rooms.filter(func(r): return r.is_fight() and r != plan.exit_room)[0]
	director.clear_room(other)
	var still_closed: bool = !opened[0]
	director.clear_room(plan.exit_room)
	var at_exit: bool = is_instance_valid(floors.portal) \
		and floors.portal.global_position == floors.get_portal_position(plan.exit_room) \
		and plan.exit_room.has_tile(SpawnPositions.world_to_tile(floors.portal.global_position))
	return still_closed and opened[0] and at_exit

func test_next_floor() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var generator: LevelGenerator = main.get_node("LevelGenerator")
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var p := player()
	var old_map: Array[Vector2i] = generator.map.duplicate()
	var old_seed: int = generator.plan.seed
	var leftover := Pickup.create(Pickup.Kind.COUPON, 2, RunState.add_coupons)
	main.add_child(leftover)
	leftover.global_position = p.global_position + Vector2(5000, 0)
	floors.open_portal()
	await frames(2)
	floors.portal.global_position = p.global_position
	await get_tree().create_timer(Portal.ARM_TIME + 0.2).timeout
	await frames(3)
	var tile: Vector2i = Vector2i((p.global_position / 16.0).floor())
	var new_floor: bool = RunState.current_floor == 2 and generator.map != old_map
	var player_on_floor: bool = generator.map_lookup.has(tile) and generator.plan.start_room.has_tile(tile)
	var cleaned: bool = !main.get_children().any(func(n): return n is Portal or n is Enemy and !n.is_queued_for_deletion())
	var reseeded: bool = generator.plan.seed != old_seed and generator.plan.floor_number == 2
	var blob: Enemy = BLOB.instantiate()
	spawner.scale_enemy_for_floor(blob)
	# one floor of health growth on floor 2, more if it rolled the Overtime event
	var expected_hp: int = roundi(100 * (1.0 + RunState.HEALTH_PER_FLOOR) * FloorEvent.enemy_health_multiplier(RunState.floor_event))
	var hp_scaled: bool = blob.get_node("HealthComponent").MAX_HEALTH == expected_hp
	blob.free()
	return new_floor and player_on_floor and cleaned and RunState.coupons == 2 and reseeded and hp_scaled

func test_elite_coupons() -> bool:
	var hook: ExperienceHook = main.get_node("ExperienceHook")
	var b: Enemy = BLOB.instantiate()
	main.add_child(b)
	b.global_position = player().global_position + Vector2(15, 0)
	b.is_elite = true
	hook.drop_loot(10, b)
	await frames(60)
	return RunState.coupons == hook.elite_coupons

func test_elite_chance() -> bool:
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var first: float = spawner.get_elite_chance()
	RunState.current_floor = 5
	var fifth: float = spawner.get_elite_chance()
	RunState.current_floor = 50
	var capped: float = spawner.get_elite_chance()
	return is_equal_approx(first, 0.04) and is_equal_approx(fifth, 0.2) and is_equal_approx(capped, spawner.elite_max_chance)

func press_start(device: int) -> void:
	var start := InputEventJoypadButton.new()
	start.device = device
	start.button_index = JOY_BUTTON_START
	start.pressed = true
	main.get_node("CoopManager")._input(start)

func joined_player(device: int) -> Player:
	press_start(device)
	await frames(3)
	for p in PlayerRegistry.players:
		if p.controller.device == device:
			return p
	return null

func test_join() -> bool:
	var p2 := await joined_player(1)
	var ok: bool = p2 != null and p2.color_row == 1 and p2.sprite.region_rect.position.y == 16 and p2.weapon != null
	press_start(1)
	await frames(2)
	return ok and PlayerRegistry.players.size() == 2

func test_downed_revive() -> bool:
	var p := player()
	var p2 := await joined_player(1)
	p.global_position = p2.global_position + Vector2(200, 0)
	p2.die()
	await frames(2)
	var downed: bool = p2.is_downed and !p2.alive and PlayerRegistry.get_nearest_player(p2.global_position) == p
	var overlay: DeathMenu = main.get_node("DeathOverlay")
	# a teammate stands next to them for the revive time
	p.global_position = p2.global_position + Vector2(5, 0)
	await get_tree().create_timer(p2.revive_time + 0.3).timeout
	var health: HealthComponent = p2.hitbox.health_component
	return downed and !overlay.is_shown and p2.alive and !p2.is_downed and is_equal_approx(health.health, health.MAX_HEALTH * 0.5)

func test_team_wipe() -> bool:
	var p := player()
	var p2 := await joined_player(1)
	var wiped := [0]
	PlayerRegistry.all_players_down.connect(func(): wiped[0] += 1)
	p2.die()
	await frames(5)
	var after_first: bool = wiped[0] == 0
	p.die()
	await get_tree().create_timer(1.0).timeout
	return after_first and wiped[0] == 1 and main.get_node("DeathOverlay").is_shown

func test_solo_death() -> bool:
	var overlay: DeathMenu = main.get_node("DeathOverlay")
	player().die()
	await frames(2)
	# the death animation plays out before the game over screen appears
	var waits_for_animation: bool = !overlay.is_shown
	await get_tree().create_timer(1.0).timeout
	return waits_for_animation and overlay.is_shown

func test_coop_camera() -> bool:
	var camera: CoopCamera = main.get_node("Camera2D")
	var p := player()
	await get_tree().create_timer(0.5).timeout
	var solo_zoom: float = camera.zoom.x
	var p2 := await joined_player(1)
	# somewhere open and far away, so walls don't push them around
	var plan: FloorPlan = main.get_node("RoomDirector").plan
	var far: FloorPlan.Room = plan.get_rooms_of_type(FloorPlan.RoomType.TREASURE)[0]
	p.active = false
	p2.active = false
	p2.global_position = SpawnPositions.tile_to_world(far.get_center())
	await get_tree().create_timer(1.5).timeout
	var centered: bool = camera.global_position.distance_to((p.global_position + p2.global_position) / 2.0) < 1.0
	return is_equal_approx(solo_zoom, camera.max_zoom) and centered and camera.zoom.x < solo_zoom

func test_tether() -> bool:
	var p := player()
	var p2 := await joined_player(1)
	p2.global_position = p.global_position + Vector2(PlayerRegistry.tether_radius + 20, 0)
	p2.velocity = Vector2(50, 10)
	p2.apply_tether()
	var outward_blocked: bool = is_zero_approx(p2.velocity.x) and is_equal_approx(p2.velocity.y, 10)
	p2.velocity = Vector2(-50, 0)
	p2.apply_tether()
	return outward_blocked and is_equal_approx(p2.velocity.x, -50)

func test_health_scaling() -> bool:
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	await joined_player(1)
	var b: Enemy = BLOB.instantiate()
	spawner.scale_enemy_for_floor(b)
	var hp: int = b.get_node("HealthComponent").MAX_HEALTH
	b.free()
	return hp == 170

func test_group_spawn() -> bool:
	var p := player()
	var p2 := await joined_player(1)
	main.get_node("FloorManager").next_floor()
	await frames(5)
	return p.global_position.distance_to(p2.global_position) < 48

func test_banking() -> bool:
	RunState.add_coupons(20)
	RunState.current_floor = 3
	player().die()
	await get_tree().create_timer(1.0).timeout
	var overlay: DeathMenu = main.get_node("DeathOverlay")
	var label_shown: bool = overlay.get_node("Control").get_children().any(func(n): return n is Label and n.text == "+11 COUPONS BANKED")
	return SaveData.last_banked == 11 and SaveData.banked_coupons == 11 and SaveData.best_floor == 3 and label_shown

func test_buy_buffs() -> bool:
	SaveData.banked_coupons = 1000
	var first_cost: int = SaveData.get_buff_cost(SaveData.Buff.DAMAGE)
	var bought: bool = SaveData.buy_buff(SaveData.Buff.DAMAGE)
	var second_cost: int = SaveData.get_buff_cost(SaveData.Buff.DAMAGE)
	for i in 10:
		SaveData.buy_buff(SaveData.Buff.DAMAGE)
	SaveData.banked_coupons = 0
	var broke: bool = !SaveData.buy_buff(SaveData.Buff.PICKUP_RADIUS)
	return bought and first_cost == 20 and second_cost == 40 and SaveData.get_buff_rank(SaveData.Buff.DAMAGE) == 5 and broke

func test_weapon_unlocks() -> bool:
	var spawner: WeaponSpawner = main.get_node("WeaponSpawner")
	var seen: Dictionary = {}
	for i in 60:
		var pickup: WeaponPickup = spawner.roll_weapon()
		seen[pickup.weapon_type] = true
		pickup.free()
	var only_starting: bool = seen.keys().all(func(t): return SaveData.STARTING_WEAPONS.has(t))
	SaveData.banked_coupons = 30
	var unlocked: bool = SaveData.buy_weapon(Global.WeaponType.BEE_GUN) and SaveData.banked_coupons == 0
	var bee_seen: bool = false
	for i in 80:
		var pickup: WeaponPickup = spawner.roll_weapon()
		bee_seen = bee_seen or pickup.weapon_type == Global.WeaponType.BEE_GUN
		pickup.free()
	return only_starting and unlocked and bee_seen

func test_buffs_apply() -> bool:
	SaveData.buff_ranks = {SaveData.Buff.DAMAGE: 2, SaveData.Buff.MAX_HEALTH: 3, SaveData.Buff.PICKUP_RADIUS: 1}
	var stats := PlayerStats.new()
	add_child(stats)
	var p2 := await joined_player(1)
	var damage: float = WeaponStats.build(1, StatSum.new()).attack_damage
	var ok: bool = is_equal_approx(damage, 11.0) and is_equal_approx(stats.pickup_radius, 46.0) \
		and p2.hitbox.health_component.MAX_HEALTH == 130 and p2.hitbox.health_component.health == 130
	stats.queue_free()
	return ok

func test_debt() -> bool:
	SaveData.bank_run(0, 2)
	var still_locked: bool = SaveData.max_unlocked_debt == 0
	SaveData.bank_run(0, 4)
	SaveData.set_debt_level(3)
	var clamped: bool = SaveData.debt_level == 1
	var multiplier: float = RunState.get_enemy_health_multiplier()
	return still_locked and SaveData.max_unlocked_debt == 1 and clamped and is_equal_approx(multiplier, 1.15)

func test_persistence() -> bool:
	SaveData.save_path = "user://test_meta.cfg"
	SaveData.persist = true
	SaveData.banked_coupons = 77
	SaveData.unlocked_weapons.append(Global.WeaponType.SNIPER_GUN)
	SaveData.buff_ranks = {SaveData.Buff.REROLLS: 2}
	SaveData.daily_best = {"2026-12-29": 5}
	SaveData.seen = {"item:whetstone": true}
	SaveData.save()
	SaveData.banked_coupons = 0
	SaveData.unlocked_weapons = []
	SaveData.buff_ranks = {}
	SaveData.daily_best = {}
	SaveData.seen = {}
	SaveData.load_save()
	var ok: bool = SaveData.banked_coupons == 77 and SaveData.is_weapon_unlocked(Global.WeaponType.SNIPER_GUN) \
		and SaveData.get_buff_rank(SaveData.Buff.REROLLS) == 2 \
		and SaveData.daily_best.get("2026-12-29") == 5 and SaveData.has_seen("item:whetstone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_meta.cfg"))
	SaveData.persist = false
	SaveData.save_path = "user://meta.cfg"
	return ok

func test_pawn_shop() -> bool:
	SaveData.banked_coupons = 50
	var shop: PawnShop = load("res://Scenes/Menu/pawn_shop.tscn").instantiate()
	add_child(shop)
	await frames(1)
	var bee_button: Button = shop.weapon_buttons[Global.WeaponType.BEE_GUN]
	var sniper_button: Button = shop.weapon_buttons[Global.WeaponType.SNIPER_GUN]
	var sniper_locked: bool = sniper_button.disabled
	bee_button.pressed.emit()
	await frames(1)
	var ok: bool = sniper_locked and SaveData.is_weapon_unlocked(Global.WeaponType.BEE_GUN) \
		and bee_button.disabled and shop.coupons_label.text == "20 COUPONS"
	shop.queue_free()
	return ok

## scans the code for sound names so a typo or a missing file fails here
## instead of going quietly silent in game
func test_sounds_exist() -> bool:
	var names: Dictionary = {}
	var pattern := RegEx.create_from_string("&\"(\\w+)\"")
	for path in find_files("res://Scripts", ".gd") + find_files("res://Scenes", ".tscn"):
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if !(line.contains("Audio.play") or line.contains("fire_sound =")): continue
			for m in pattern.search_all(line):
				names[StringName(m.get_string(1))] = path
	for sound in Pickup.SOUND.values():
		names[sound] = "Pickup.gd"
	for sound in Audio.VOLUME.keys():
		names[sound] = "Audio.gd"
	var ok: bool = names.size() > 30
	for sound in names:
		if !ResourceLoader.exists(Audio.SFX_DIR + sound + ".wav") and !ResourceLoader.exists(Audio.MUSIC_DIR + sound + ".ogg"):
			print("    missing sound %s (used in %s)" % [sound, names[sound]])
			ok = false
	for act in 3:
		RunState.current_floor = act * RunState.FLOORS_PER_ACT + 1
		if !ResourceLoader.exists(Audio.MUSIC_DIR + Audio.get_floor_track() + ".ogg"):
			ok = false
	RunState.current_floor = 1
	return ok

func find_files(dir: String, extension: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(extension):
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		found.append_array(find_files(dir.path_join(sub), extension))
	return found

func test_music_follows_floor() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var director: RoomDirector = main.get_node("RoomDirector")
	floors.announce_floor()
	var act_one: bool = Audio.current_music == &"act1"
	RunState.current_floor = 4
	floors.announce_floor()
	var act_two: bool = Audio.current_music == &"act2"
	RunState.current_floor = 1
	var room: FloorPlan.Room = director.plan.exit_room
	director.spawn_boss(room)
	var boss_music: bool = Audio.current_music == &"boss"
	room.type = FloorPlan.RoomType.BOSS
	director.clear_room(room)
	var back: bool = Audio.current_music == &"act1"
	return act_one and act_two and boss_music and back

func test_sound_repeat_limit() -> bool:
	Audio.last_played_msec.clear()
	Audio.play(&"coupon")
	var first: int = Audio.last_played_msec.get(&"coupon", -1)
	Audio.play(&"coupon")
	var unchanged: bool = Audio.last_played_msec[&"coupon"] == first
	# a different sound isn't held back
	Audio.play(&"hit")
	var other: bool = Audio.last_played_msec.has(&"hit")
	# the limit is in real time, which headless frames can outrun
	while Time.get_ticks_msec() <= first + Audio.MIN_REPEAT_MSEC:
		await get_tree().process_frame
	Audio.play(&"coupon")
	var later: bool = Audio.last_played_msec[&"coupon"] > first
	return first >= 0 and unchanged and other and later

func test_volume_settings() -> bool:
	var menu: PauseMenu = main.get_node("PauseMenu")
	var before: float = SaveData.sfx_volume
	menu.sfx_button.pressed.emit()
	var stepped: bool = is_equal_approx(SaveData.sfx_volume, snappedf(before + PauseMenu.VOLUME_STEP, PauseMenu.VOLUME_STEP))
	var bus: int = AudioServer.get_bus_index(&"Sfx")
	var applied: bool = is_equal_approx(AudioServer.get_bus_volume_db(bus), linear_to_db(SaveData.sfx_volume))
	# wraps round to off and mutes the bus
	for i in 6:
		if SaveData.sfx_volume == 0.0: break
		menu.sfx_button.pressed.emit()
	var muted: bool = SaveData.sfx_volume == 0.0 and AudioServer.is_bus_mute(bus)
	var labelled: bool = menu.sfx_button.text == "SOUND 0%"
	SaveData.sfx_volume = 0.8
	SaveData.music_volume = 0.6
	Audio.apply_volumes()
	return stepped and applied and muted and labelled and bus > 0

func test_biomes() -> bool:
	var generator: LevelGenerator = main.get_node("LevelGenerator")
	var ok: bool = true
	for act in 4:
		RunState.current_floor = act * RunState.FLOORS_PER_ACT + 1
		generator.generate_level()
		var biome: Biome.Type = Biome.for_act(act)
		ok = ok and Biome.current() == biome and generator.tileset == Biome.TILESET[biome] \
			and Audio.get_floor_track() == Biome.MUSIC[biome]
		# the ground really is painted from that act's tile sheet
		var start: Vector2i = generator.plan.start_room.get_center()
		ok = ok and generator.tilemap.get_cell_source_id(LevelGenerator.Layer.GROUND, start) == Biome.TILESET[biome]
	# endless mode comes back round to the first act's look
	ok = ok and Biome.for_act(3) == Biome.Type.STOCKROOM
	RunState.current_floor = 1
	return ok

func test_biome_enemy_pool() -> bool:
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var ok: bool = true
	for check in [[1, Biome.Type.STOCKROOM], [7, Biome.Type.LANDFILL]]:
		RunState.current_floor = check[0]
		var allowed: Array = Biome.get_enemy_weights(check[1]).keys().map(func(scene): return scene.resource_path)
		var seen: Dictionary = {}
		for i in 150:
			var enemy: Enemy = spawner.pick_enemy()
			seen[enemy.scene_file_path] = true
			if check[0] == 1 and enemy.attack_scene != null:
				ok = false
			enemy.free()
		ok = ok and seen.keys().all(func(path): return allowed.has(path))
		if check[0] == 7:
			ok = ok and seen.has(Biome.RUNAWAY_CART.resource_path) and seen.has(Biome.EYE_BAT.resource_path)
		else:
			ok = ok and seen.has(Biome.ROOMBA.resource_path)
	RunState.current_floor = 1
	return ok

func test_roomba() -> bool:
	var p := player()
	p.active = false
	var roomba: Roomba = Biome.ROOMBA.instantiate()
	main.add_child(roomba)
	# well outside the player's pickup radius
	var at: Vector2 = p.global_position + Vector2(p.stats.pickup_radius + 40.0, 0)
	roomba.global_position = at + Vector2(12, 0)
	var coupon := Pickup.create(Pickup.Kind.COUPON, 3, RunState.add_coupons)
	main.add_child(coupon)
	coupon.global_position = at
	await frames(90)
	var hoovered: bool = !is_instance_valid(coupon) and roomba.bag.size() == 1
	var before: int = get_tree().get_nodes_in_group(Pickup.GROUP).size()
	roomba.die()
	await frames(3)
	var spilled: Array = get_tree().get_nodes_in_group(Pickup.GROUP).filter(
		func(n): return n.kind == Pickup.Kind.COUPON and n.value == 3)
	return hoovered and spilled.size() == 1 and get_tree().get_nodes_in_group(Pickup.GROUP).size() > before

func test_raccoon_caught() -> bool:
	var p := player()
	p.active = false
	RunState.add_coupons(10)
	var raccoon: Raccoon = Biome.RACCOON.instantiate()
	main.add_child(raccoon)
	raccoon.global_position = p.global_position + Vector2(4, 0)
	var expected: int = raccoon.get_steal_amount()
	for i in 30:
		await frames(1)
		if raccoon.phase == Raccoon.Phase.FLEE: break
	var stole: bool = raccoon.phase == Raccoon.Phase.FLEE and raccoon.stolen == expected and RunState.coupons == 10 - expected
	var left: int = RunState.coupons
	var payback: int = roundi(expected * raccoon.payback_multiplier)
	raccoon.die()
	# the payback drops land next to the raccoon; walk the player over them
	await frames(2)
	for node in get_tree().get_nodes_in_group(Pickup.GROUP):
		node.global_position = p.global_position
	await frames(30)
	return stole and payback > expected and RunState.coupons == left + payback

func test_raccoon_escapes() -> bool:
	var p := player()
	p.active = false
	RunState.add_coupons(10)
	var kills: int = RunState.enemies_killed
	var raccoon: Raccoon = Biome.RACCOON.instantiate()
	raccoon.flee_time = 0.3
	main.add_child(raccoon)
	raccoon.global_position = p.global_position + Vector2(4, 0)
	var escaped := [false]
	raccoon.escaped.connect(func(): escaped[0] = true)
	await frames(60)
	var after: int = RunState.coupons
	await frames(30)
	var drops: Array = get_tree().get_nodes_in_group(Pickup.GROUP)
	return escaped[0] and !is_instance_valid(raccoon) and after < 10 and RunState.coupons == after \
		and drops.is_empty() and RunState.enemies_killed == kills

func test_runaway_cart() -> bool:
	var p := player()
	p.active = false
	var cart: RunawayCart = Biome.RUNAWAY_CART.instantiate()
	cart.rest_time_range = Vector2(0.05, 0.05)
	main.add_child(cart)
	cart.global_position = p.global_position + Vector2(30, 0)
	var normal: int = cart.contact_attack.damage
	var saw: Dictionary = {}
	var charge_damage: int = 0
	for i in 400:
		await frames(1)
		if !is_instance_valid(cart): return false
		saw[cart.phase] = true
		if cart.phase == RunawayCart.Phase.CHARGE:
			charge_damage = cart.contact_attack.damage
		if cart.phase == RunawayCart.Phase.STUNNED: break
	var stunned: bool = cart.phase == RunawayCart.Phase.STUNNED
	return saw.has(RunawayCart.Phase.WIND_UP) and saw.has(RunawayCart.Phase.CHARGE) and stunned \
		and charge_damage > normal and cart.contact_attack.damage == normal

## swaps the player's starting weapon for another one
func give_weapon(weapon_type: Global.WeaponType) -> Weapon:
	var p := player()
	p.active = false
	for weapon in p.backpack.get_weapons():
		p.backpack.remove(weapon)
	p.backpack.auto_place(InventoryItem.create(Catalog.get_weapon_item(weapon_type)))
	await frames(2)
	return p.weapon

func count_new_attacks(script: Script, during: Callable) -> Array:
	var spawned: Array = []
	var counter := func(node: Node): if node.get_script() == script: spawned.append(node)
	main.child_entered_tree.connect(counter)
	await during.call()
	main.child_entered_tree.disconnect(counter)
	return spawned

func test_weapon_registry() -> bool:
	var spawner: WeaponSpawner = main.get_node("WeaponSpawner")
	for weapon_type in Global.WeaponType.values():
		var ok: bool = WeaponManager.WEAPON_SCENES.has(weapon_type) and SaveData.WEAPON_NAME.has(weapon_type) \
			and Catalog.weapon_items.has(weapon_type) and weapon_type < spawner.weapon_pickups.size() \
			and (SaveData.STARTING_WEAPONS.has(weapon_type) or SaveData.WEAPON_PRICE.has(weapon_type))
		if ok:
			var pickup: WeaponPickup = spawner.weapon_pickups[weapon_type].instantiate()
			ok = pickup.weapon_type == weapon_type
			pickup.free()
		if !ok:
			print("    incomplete weapon: ", weapon_type)
			return false
	return Global.WeaponType.size() == 9

func test_leaf_blower() -> bool:
	var weapon: Weapon = await give_weapon(Global.WeaponType.LEAF_BLOWER)
	var gusts: Array = await count_new_attacks(GustAttack, func(): weapon.spawn_attack(WeaponStats.new()))
	var cone: bool = gusts.size() == 3 and gusts.all(func(g): return g.pierce_count > 10)
	# a gust shoves a blob further than a revolver shot does
	var open: Vector2 = find_open_row(6)
	var pushes: Array = []
	for scene in [NINJA, load("res://Scenes/Attacks/gust_attack.tscn")]:
		var b: Enemy = BLOB.instantiate()
		main.add_child(b)
		b.global_position = open + Vector2(40, 0)
		b.get_node("StateMachine").process_mode = Node.PROCESS_MODE_DISABLED
		await frames(2)
		var shot: RangedAttack = scene.instantiate()
		shot.global_position = open + Vector2(20, -3)
		main.add_child(shot)
		var start_x: float = b.global_position.x
		await frames(25)
		pushes.append(b.global_position.x - start_x)
		b.queue_free()
		await frames(2)
	# and gusts don't last
	await get_tree().create_timer(0.4).timeout
	var faded: bool = gusts.all(func(g): return !is_instance_valid(g))
	return cone and pushes[1] > pushes[0] + 1.0 and faded

func test_stapler() -> bool:
	var weapon: Weapon = await give_weapon(Global.WeaponType.STAPLER)
	var staples: Array = await count_new_attacks(StapleAttack, func():
		weapon.spawn_attack(WeaponStats.new())
		await get_tree().create_timer(0.3).timeout)
	var burst: bool = staples.size() == 3
	var open: Vector2 = find_open_row(6)
	var b: Enemy = BLOB.instantiate()
	main.add_child(b)
	b.global_position = open + Vector2(48, 0)
	await frames(2)
	var staple: StapleAttack = load("res://Scenes/Attacks/staple_attack.tscn").instantiate()
	staple.pin_chance = 1.0
	staple.global_position = open + Vector2(16, -3)
	main.add_child(staple)
	var pinned := [false]
	for i in 30:
		await frames(1)
		if is_instance_valid(b) and b.is_frozen:
			pinned[0] = true
			break
	# bosses shrug it off
	var boss: Enemy = load("res://Scenes/Entities/Enemies/boss.tscn").instantiate()
	main.add_child(boss)
	boss.global_position = open + Vector2(400, 400)
	var boss_staple: StapleAttack = load("res://Scenes/Attacks/staple_attack.tscn").instantiate()
	boss_staple.pin_chance = 1.0
	main.add_child(boss_staple)
	boss_staple.global_position = open + Vector2(-400, -400)
	boss_staple.inflict(boss.get_node("HitboxComponent"))
	var boss_free: bool = !boss.is_frozen
	boss.queue_free()
	return burst and pinned[0] and boss_free

func test_frisbee() -> bool:
	var weapon: Weapon = await give_weapon(Global.WeaponType.FRISBEE)
	var thrown: Array = await count_new_attacks(FrisbeeAttack, func(): weapon.spawn_attack(WeaponStats.new()))
	var knows_thrower: bool = thrown.size() == 1 and thrown[0].thrower == player()
	for f in thrown:
		f.queue_free()
	var open: Vector2 = find_open_row(8)
	var p := player()
	p.global_position = open
	var b: Enemy = BLOB.instantiate()
	main.add_child(b)
	b.global_position = open + Vector2(40, 0)
	b.get_node("StateMachine").process_mode = Node.PROCESS_MODE_DISABLED
	b.knockback_resistance = 1.0
	var hits := [0]
	b.get_node("HitboxComponent").damaged.connect(func(_a, _c, _x): hits[0] += 1)
	await frames(2)
	var disc: FrisbeeAttack = load("res://Scenes/Attacks/frisbee_attack.tscn").instantiate()
	disc.thrower = p
	disc.global_position = open + Vector2(6, 0)
	main.add_child(disc)
	var caught := [false]
	disc.tree_exited.connect(func(): caught[0] = true)
	await get_tree().create_timer(2.0).timeout
	return knows_thrower and hits[0] == 2 and caught[0]

func test_daily_run() -> bool:
	RunState.start_daily()
	RunState.reset()
	var first: int = RunState.run_seed
	var character: CharacterData = Catalog.get_selected_character()
	RunState.reset()
	var same: bool = RunState.run_seed == first and RunState.get_floor_seed() == hash([first, 1])
	# even a locked character can be the daily one
	var locked_ok: bool = character == Catalog.get_daily_character(RunState.daily_date)
	var other_day: bool = RunState.get_daily_seed("2000-01-01") != first
	RunState.start_normal()
	RunState.reset()
	var normal: bool = Catalog.get_selected_character().id == &"clerk"
	return same and locked_ok and other_day and normal and RunState.daily_date == RunState.get_today()

func test_daily_results() -> bool:
	SaveData.max_unlocked_debt = 3
	SaveData.debt_level = 3
	RunState.start_daily()
	var no_debt: bool = SaveData.get_active_debt() == 0 and is_equal_approx(SaveData.get_debt_health_multiplier(), 1.0)
	SaveData.bank_run(10, 3)
	SaveData.bank_run(10, 6)
	SaveData.bank_run(10, 2)
	var best: bool = SaveData.daily_best[RunState.daily_date] == 6
	# daily runs don't unlock debt levels
	var no_unlock: bool = SaveData.max_unlocked_debt == 3
	RunState.start_normal()
	var debt_back: bool = SaveData.get_active_debt() == 3
	return no_debt and best and no_unlock and debt_back

func test_debt_rules() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var director: RoomDirector = main.get_node("RoomDirector")
	var room: FloorPlan.Room = director.plan.rooms.filter(func(r): return r.type == FloorPlan.RoomType.COMBAT)[0]
	SaveData.max_unlocked_debt = 5
	var results: Array = []
	for level in [0, 2, 3, 4, 5]:
		SaveData.debt_level = level
		results.append([floors.apply_sale(100), SaveData.get_debt_heart_multiplier(), director.get_wave_count(room), SaveData.get_bonus_max_health()])
	var base: Array = results[0]
	var ok: bool = results[1][0] == 125 and results[2][1] == 0.5 and results[3][2] == base[2] + 1 \
		and results[4][3] == base[3] - 20 and results[1][1] == 1.0
	# bosses don't get an extra wave
	room.type = FloorPlan.RoomType.BOSS
	ok = ok and director.get_wave_count(room) == 1
	room.type = FloorPlan.RoomType.COMBAT
	var text: String = SaveData.get_debt_rules_text(5)
	SaveData.debt_level = 0
	return ok and text.contains("Shop prices") and text.contains("20 less") and SaveData.get_debt_rules_text(0).contains("No debt")

func test_codex_marks() -> bool:
	var p := player()
	# starting items count as seen
	var starters: bool = p.backpack.items.all(func(i): return SaveData.has_seen("item:" + i.data.id))
	p.receive_item(InventoryItem.create(Catalog.get_item(&"snow_globe")))
	var found: bool = SaveData.has_seen("item:snow_globe") and !SaveData.has_seen("item:fortune_cookie")
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var roomba: Enemy = Biome.ROOMBA.instantiate()
	spawner.spawn_extra_enemy(roomba, p.global_position + Vector2(300, 300))
	return starters and found and SaveData.has_seen("enemy:roomba") and !SaveData.has_seen("enemy:final_bill")

func test_codex_screen() -> bool:
	SaveData.seen = {"item:whetstone": true, "enemy:blob": true}
	var codex: Codex = load("res://Scenes/Menu/codex.tscn").instantiate()
	add_child(codex)
	await frames(2)
	var counts: bool = codex.counts_label.text.contains("ITEMS 1/%d" % (Catalog.TRINKETS.size() + Catalog.WEAPONS.size())) \
		and codex.counts_label.text.contains("ENEMIES 1/%d" % Codex.ENEMIES.size())
	# every enemy scene in the game is listed
	var scenes: Array = Biome.BOSS.values()
	for biome in Biome.Type.values():
		scenes.append_array(Biome.get_enemy_weights(biome).keys())
	var listed: bool = scenes.all(func(scene): return Codex.ENEMIES.has(scene.resource_path.get_file().get_basename()))
	codex.show_info("???", "Not found yet.")
	var hidden: bool = codex.info_name.text == "???"
	codex.queue_free()
	return counts and listed and hidden

func test_main_menu_buttons() -> bool:
	var menu: MainMenu = load("res://Scenes/Menu/main_menu.tscn").instantiate()
	add_child(menu)
	await frames(1)
	var ok: bool = true
	for path in ["UI Pivot/DailyButton", "UI Pivot/CodexButton"]:
		var button: Button = menu.get_node(path)
		for connection in button.pressed.get_connections():
			if connection.callable.get_method() == "_on_play_button_pressed":
				ok = false
	# five buttons, none overlapping, all on screen
	var tops: Array = ["PlayButton", "DailyButton", "PawnShopButton", "CodexButton", "ExitButton"].map(
		func(n): return menu.get_node("UI Pivot/" + n).offset_top)
	var spaced: bool = tops[4] + MainMenu.MENU_BUTTON_HEIGHT < 1080
	for i in 4:
		spaced = spaced and tops[i + 1] - tops[i] >= MainMenu.MENU_BUTTON_HEIGHT
	menu.queue_free()
	return ok and spaced

func test_thrifty_elite() -> bool:
	var hook: ExperienceHook = main.get_node("ExperienceHook")
	var b: Enemy = BLOB.instantiate()
	var affix := EliteAffix.new()
	affix.affix = EliteAffix.Affix.THRIFTY
	b.add_child(affix)
	main.add_child(b)
	b.global_position = player().global_position + Vector2(15, 0)
	hook.drop_loot(10, b)
	await frames(60)
	return RunState.coupons == hook.elite_coupons * EliteAffix.THRIFTY_COUPON_MULTIPLIER
