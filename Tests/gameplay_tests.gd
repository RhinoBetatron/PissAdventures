extends Node2D
## Headless integration tests that run against the real main scene. Run with:
## godot --headless --path . res://Tests/gameplay_tests.tscn

const MAIN := preload("res://Scenes/Misc/main.tscn")
const BLOB := preload("res://Scenes/Entities/Enemies/blob.tscn")
const NINJA := preload("res://Scenes/Attacks/ninja_star_attack.tscn")
const ENEMY_PROJ := preload("res://Scenes/Attacks/EnemyAttacks/enemy_projectile_attack.tscn")
const PLAYER := preload("res://Scenes/Entities/player.tscn")
const WEAPON_MANAGER := preload("res://Scripts/Misc/WeaponManager.gd")
const PENCIL_PICKUP := preload("res://Scenes/Weapons/PencilWeapon/pencil_weapon_pickup.tscn")
const SNIPER_PICKUP := preload("res://Scenes/Weapons/SniperWeapon/sniper_weapon_pick_up.tscn")

var failures: int = 0
var main: Node

func _ready() -> void:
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
	await run("legendary upgrades apply 2.5x their amount", test_rarity_multiplier)
	await run("rerolls are limited and re-roll the cards", test_reroll)
	await run("killed enemies drop xp gems that fly to the player", test_xp_gem)
	await run("coupons are collected into the run", test_coupon_pickup)
	await run("coupons buy rerolls once free ones are gone", test_coupon_reroll)
	await run("clearing enough waves opens the portal", test_portal_opens)
	await run("entering the portal starts a fresh, harder floor", test_next_floor)
	await run("elites drop guaranteed coupons", test_elite_coupons)
	await run("elite chance grows with each floor", test_elite_chance)
	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func run(name: String, test: Callable) -> void:
	Global.reset()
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
	p2.stats = main.get_node("PlayerStats")
	p2.controller = controller
	p2.spawn_positions = main.get_node("SpawnPositions")
	var slot := Node2D.new()
	slot.name = "WeaponSlot"
	slot.position = Vector2(0, -7)
	p2.add_child(slot)
	p2.weapon_slot = slot
	var manager: WeaponManager = WEAPON_MANAGER.new()
	manager.player = p2
	manager.start_weapon = Global.WeaponType.REVOLVER
	slot.add_child(manager)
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
	var p1_kept: bool = !p.weapon.scene_file_path.contains("sniper")
	return p2.weapon.scene_file_path.contains("sniper") and p1_kept and !is_instance_valid(pickup)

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
	controller.queue_free()
	keyboard.queue_free()
	return ok

func count_player_attacks() -> int:
	return main.get_children().filter(func(n): return n is Attack and n.is_player_attack).size()

func test_bogo() -> bool:
	var p := player()
	p.active = false
	p.stats.projectile_count = 1
	p.stats.bogo_stacks = 1
	# count attacks as they spawn, some may hit a wall and vanish immediately
	var spawned := [0]
	var counter := func(node: Node): if node is Attack and node.is_player_attack: spawned[0] += 1
	main.child_entered_tree.connect(counter)
	for i in 7:
		p.weapon.spawn_attack(p.stats)
	main.child_entered_tree.disconnect(counter)
	return p.stats.get_bogo_interval() == 7 and spawned[0] == 8

func test_weapon_level_up() -> bool:
	var p := player()
	var manager: WeaponManager = p.weapon_manager
	var weapon := p.weapon
	manager.assign_weapon(manager.current_type)
	await frames(2)
	var same_weapon: bool = p.weapon == weapon and weapon.level == 2
	for i in 10:
		manager.assign_weapon(manager.current_type)
	return same_weapon and weapon.level == Weapon.MAX_LEVEL

func test_rarity_multiplier() -> bool:
	var card: UpgradeSelectionUIContainer = main.get_node("UpgradeOverlay/Control/ColorRect/UpgradeContainer/Content1")
	var stats: PlayerStats = main.get_node("PlayerStats")
	card.data = load("res://CustomResources/UpgradeData/crit_chance_upgrade.tres")
	card.rarity = UpgradeData.Rarity.LEGENDARY
	var before: float = stats.crit_chance
	card.apply_upgrade()
	await frames(1)
	main.get_node("UpgradeOverlay").is_paused = false
	get_tree().paused = false
	return is_equal_approx(stats.crit_chance - before, 0.05 * 2.5)

func test_reroll() -> bool:
	var ui: UpgradeUI = main.get_node("UpgradeOverlay")
	var rolls := [0]
	ui.on_pause.connect(func(): rolls[0] += 1)
	ui.pause()
	for i in 5:
		ui.reroll()
	var ok: bool = rolls[0] == 1 + ui.rerolls_per_run and ui.rerolls_left == 0 and ui.reroll_button.disabled
	ui.pause()
	return ok and !get_tree().paused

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
	ui.pause()
	ui.rerolls_left = 0
	RunState.add_coupons(12)
	ui.reroll()
	var bought: bool = rolls[0] == 2 and RunState.coupons == 2 and ui.reroll_cost == 15
	ui.reroll()
	var refused: bool = rolls[0] == 2 and RunState.coupons == 2
	ui.pause()
	return bought and refused

func test_portal_opens() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var opened := [false]
	floors.portal_opened.connect(func(_p): opened[0] = true)
	for i in floors.get_waves_needed():
		# kill the current wave the moment its enemies exist
		await frames(1)
		for enemy in spawner.enemy_wave.keys():
			if is_instance_valid(enemy):
				enemy.free()
		await frames(2)
	return opened[0] and floors.waves_cleared >= floors.get_waves_needed() and is_instance_valid(floors.portal)

func test_next_floor() -> bool:
	var floors: FloorManager = main.get_node("FloorManager")
	var generator: LevelGenerator = main.get_node("LevelGenerator")
	var spawner: EnemySpawner = main.get_node("EnemySpawner")
	var p := player()
	var old_map: Array[Vector2i] = generator.map.duplicate()
	var leftover := Pickup.create(Pickup.Kind.COUPON, 2, RunState.add_coupons)
	main.add_child(leftover)
	leftover.global_position = p.global_position + Vector2(5000, 0)
	floors.open_portal()
	await frames(2)
	floors.portal.global_position = p.global_position
	await frames(5)
	var tile: Vector2i = Vector2i((p.global_position / 16.0).floor())
	var new_floor: bool = RunState.current_floor == 2 and generator.map != old_map
	var player_on_floor: bool = generator.map_lookup.has(tile)
	var cleaned: bool = !main.get_children().any(func(n): return n is Portal or n is Enemy and !n.is_queued_for_deletion())
	# wait for the new wave and check enemies got tougher
	await frames(10)
	var scaled: bool = spawner.enemy_wave.keys().all(func(e): return e.get_node("HealthComponent").MAX_HEALTH > 0) \
		and spawner.wave_score == EnemySpawner.BASE_WAVE_SCORE + EnemySpawner.WAVE_SCORE_PER_FLOOR + 20
	var blob: Enemy = BLOB.instantiate()
	spawner.scale_enemy_for_floor(blob)
	var hp_scaled: bool = blob.get_node("HealthComponent").MAX_HEALTH == 125
	blob.free()
	return new_floor and player_on_floor and cleaned and RunState.coupons == 2 and scaled and hp_scaled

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
