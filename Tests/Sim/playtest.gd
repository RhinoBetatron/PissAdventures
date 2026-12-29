extends Node
## Automated playtest: plays whole runs with BotController and reports how
## far each got, how long floors took and where it died. Not part of the
## regular test suites. Run as fast as the machine allows with:
## godot --headless --fixed-fps 60 --path . res://Tests/Sim/playtest.tscn
## Environment: RUNS (default 6), START (first run index, picks the character),
## STRATEGY (clear / rush), MAX_FLOOR (default 9)

const MAIN := preload("res://Scenes/Misc/main.tscn")
const STEP: float = 1.0 / 60.0
## give up on a run after this many simulated seconds
const MAX_TIME: float = 1800.0
## no room cleared or floor changed for this long means the bot is stuck
const STUCK_TIME: float = 180.0

var results: Array[Dictionary] = []

func _ready() -> void:
	# keep driving the game while it's paused for level-ups and the backpack
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveData.persist = false
	var runs: int = int(OS.get_environment("RUNS")) if OS.get_environment("RUNS") != "" else 6
	var strategy: BotController.Strategy = BotController.Strategy.RUSH_EXIT if OS.get_environment("STRATEGY") == "rush" else BotController.Strategy.CLEAR_ALL
	var max_floor: int = int(OS.get_environment("MAX_FLOOR")) if OS.get_environment("MAX_FLOOR") != "" else 9
	var start: int = int(OS.get_environment("START")) if OS.get_environment("START") != "" else 0
	# START_FLOOR=9 drops the bot straight onto a later floor, e.g. to fight a boss
	start_floor = int(OS.get_environment("START_FLOOR")) if OS.get_environment("START_FLOOR") != "" else 1
	for i in range(start, start + runs):
		var result: Dictionary = await play(i, strategy, max_floor)
		results.append(result)
		print("RUN %d %s" % [i, JSON.stringify(result)])
	print_summary()
	get_tree().quit()

var start_floor: int = 1

func play(index: int, strategy: BotController.Strategy, max_floor: int) -> Dictionary:
	Global.reset()
	SaveData.wipe()
	SaveData.unlocked_weapons = [0, 1, 2, 3, 4, 5]
	RunState.current_floor = start_floor
	var character: CharacterData = Catalog.characters[index % Catalog.characters.size()]
	SaveData.selected_character = character.id
	var main: Node = MAIN.instantiate()
	var bot := BotController.new()
	bot.strategy = strategy
	main.get_node("Player").controller = bot
	add_child(main)
	main.add_child(bot)
	await get_tree().physics_frame
	var player: Player = main.get_node("Player")
	bot.setup(main, player)
	var director: RoomDirector = main.get_node("RoomDirector")
	var hook: ExperienceHook = main.get_node("ExperienceHook")
	var rooms_cleared: Array = [0]
	director.room_cleared.connect(func(_r): rooms_cleared[0] += 1)
	# shots fired and hits landed since the last progress, for stuck reports
	var activity: Array = [0, 0]
	main.get_node("EnemySpawner").enemy_spawned.connect(func(enemy: Enemy):
		enemy.get_node("HitboxComponent").damaged.connect(func(_a, _c, _x): activity[1] += 1))
	main.child_entered_tree.connect(func(node: Node): if node is Attack and node.is_player_attack: activity[0] += 1)
	# what hurt the player, by attack, to find overtuned enemies
	var damage_taken: Dictionary = {}
	player.hitbox.damaged.connect(func(amount: int, _crit: bool, attack: Attack):
		var source: String = "?"
		if is_instance_valid(attack):
			var owner: Node = attack.get_parent() if attack.get_parent() is Enemy else attack
			source = owner.scene_file_path.get_file().get_basename() if owner.scene_file_path != "" else String(owner.name)
		damage_taken[source] = damage_taken.get(source, 0) + amount)

	var time: float = 0.0
	var last_progress: float = 0.0
	var last_floor: int = RunState.current_floor
	var last_rooms: int = 0
	var floor_started: float = 0.0
	var floor_times: Array = []
	var lowest_health: float = 1.0
	var reason: String = "timeout"
	while time < MAX_TIME:
		await get_tree().physics_frame
		time += STEP
		automate_menus(main, player)
		if !get_tree().paused and director.active_room == null:
			pack_found_items(player)
		var health: HealthComponent = player.hitbox.health_component
		lowest_health = minf(lowest_health, health.health / health.MAX_HEALTH)
		if RunState.current_floor != last_floor:
			floor_times.append(snappedf(time - floor_started, 0.1))
			floor_started = time
			last_floor = RunState.current_floor
			last_progress = time
			activity[0] = 0
			activity[1] = 0
		if rooms_cleared[0] != last_rooms:
			last_rooms = rooms_cleared[0]
			last_progress = time
			activity[0] = 0
			activity[1] = 0
		if PlayerRegistry.get_living_players().is_empty():
			reason = "died"
			break
		if RunState.is_won:
			reason = "won the run"
			break
		if RunState.current_floor > max_floor:
			reason = "won"
			break
		if time - last_progress > STUCK_TIME:
			var enemies: Array = bot.get_enemies().map(func(e): return [e.scene_file_path.get_file().get_basename(), SpawnPositions.world_to_tile(e.global_position),
				"hp", e.get_node("HealthComponent").health, "elite", e.is_elite,
				"sight", has_line_of_sight(main, player.global_position, e.global_position),
				"in_room", director.active_room.has_tile(SpawnPositions.world_to_tile(e.global_position)) if director.active_room else null,
				"state", e.get_node("StateMachine").current_state.name if e.has_node("StateMachine") else "-",
				"hittable", e.get_node("HitboxComponent").can_take_damage(), "frozen", e.is_frozen])
			enemies.append(["player", "attacking", player.is_attacking, "alive", player.alive, "active", player.active,
				"weapon", player.weapon != null, "cooldown", player.weapon.is_on_cooldown if player.weapon else null,
				"shots", main.get_children().filter(func(n): return n is Attack and n.is_player_attack).size(),
				"held", bot.is_attack_held(), "aim", bot.aim, "dir", bot.direction])
			enemies.append(["shots_since_progress", activity[0], "hits_since_progress", activity[1], "time_scale", Engine.time_scale, "hit_stopped", GameFeel.is_hit_stopped, "paused", get_tree().paused,
				"weapons", player.weapon_manager.weapons.values().map(func(w): return [w.name, w.is_on_cooldown])])
			reason = "stuck at %s heading %s locked=%s enemies=%s" % [SpawnPositions.world_to_tile(player.global_position), bot.path_target, director.active_room != null, enemies]
			break
	var result := {
		"character": character.id,
		"strategy": BotController.Strategy.keys()[strategy],
		"floor": RunState.current_floor,
		"reason": reason,
		"time": snappedf(time, 0.1),
		"floor_times": floor_times,
		"rooms": rooms_cleared[0],
		"level": hook.lvl,
		"items": player.backpack.items.size(),
		"weapons": player.backpack.get_weapons().size(),
		"coupons": RunState.coupons,
		"lowest_health": snappedf(lowest_health, 0.01),
		"died_in": director.active_room.type if director.active_room != null else -1,
		"damage_taken": damage_taken,
	}
	get_tree().paused = false
	main.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	return result

## picks the first level-up card and packs it, like a player who doesn't think
func automate_menus(main: Node, player: Player) -> void:
	var flow: UpgradeUI = main.get_node("UpgradeOverlay")
	var backpack_ui: BackpackUI = flow.backpack_ui
	if backpack_ui != null and backpack_ui.visible:
		if backpack_ui.held != null:
			var spot: Vector2i = find_spot(player, backpack_ui.held)
			if spot != Backpack.NO_CELL:
				backpack_ui.cursor = spot
				backpack_ui.interact()
		if !backpack_ui.try_close():
			backpack_ui.sell_held()
			backpack_ui.try_close()
	elif flow.visible:
		var cards: Array = flow.get_cards()
		if !cards.is_empty() and cards[0].item != null:
			cards[0].choose()

func pack_found_items(player: Player) -> void:
	for item in player.stash.duplicate():
		var spot: Vector2i = find_spot(player, item)
		if spot != Backpack.NO_CELL:
			player.take_from_stash(item)
			player.backpack.place(item, spot)

## next to a weapon if the item boosts weapons, otherwise anywhere it fits
func find_spot(player: Player, item: InventoryItem) -> Vector2i:
	var weapons: Array[InventoryItem] = player.backpack.get_weapons()
	if !item.is_weapon() and item.data.has_weapon_stats() and !weapons.is_empty():
		return player.backpack.find_spot_next_to(item, weapons[0])
	return player.backpack.find_free_spot(item)

func has_line_of_sight(main: Node, from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, CollisionLayers.TERRAIN)
	return main.get_world_2d().direct_space_state.intersect_ray(query).is_empty()

func print_summary() -> void:
	var floors: Array = results.map(func(r): return r.floor)
	var deaths: Array = results.filter(func(r): return r.reason == "died")
	print("SUMMARY runs=%d average_floor=%.1f best=%d deaths=%d won=%d stuck=%d timeouts=%d" % [
		results.size(),
		floors.reduce(func(a, b): return a + b, 0) / float(maxi(results.size(), 1)),
		floors.max() if !floors.is_empty() else 0,
		deaths.size(),
		results.filter(func(r): return r.reason == "won").size(),
		results.filter(func(r): return r.reason.begins_with("stuck")).size(),
		results.filter(func(r): return r.reason == "timeout").size(),
	])
	var died_on: Dictionary = {}
	for r in deaths:
		died_on[r.floor] = died_on.get(r.floor, 0) + 1
	print("DEATHS BY FLOOR ", died_on)
