class_name RoomDirector extends Node

## Runs the rooms of a floor. Walking into a fight room locks its doors and
## starts its waves; clearing them opens the doors and drops a reward.
## Clearing the exit room (or beating the boss) opens the portal.

## coupons a Piggy Bank saves for each room cleared
const PIGGY_BANK_PER_ROOM: int = 2

@export var level_generator: LevelGenerator
@export var spawn_positions: SpawnPositions
@export var enemy_spawner: EnemySpawner

## enemy score of a room's first wave on floor 1
@export var base_budget: int = 8
@export var budget_per_floor: int = 5
## each wave of a room is a bit bigger than the one before
@export var budget_per_wave: int = 4
## pause between one wave dying and the next one's warning
@export var wave_gap: float = 0.8
## chance for a cleared combat room to also drop an item
@export var combat_item_chance: float = 0.3
## chance for a cleared room to drop a heart; elite rooms always do
@export var heart_chance: float = 0.35

var plan: FloorPlan
var cleared: Dictionary = {}
var active_room: FloorPlan.Room
var waves_left: int = 0
var wave: Array[Enemy] = []
var is_wave_pending: bool = false
var barrier: DoorBarrier
## the current act's boss once it's spawned (a Boss or a KingFroggy)
var boss: Enemy
var containment_timer: float = 0.0
var spike_fields: Array[SpikeField] = []
var vault_doors: Array[VaultDoor] = []
## how often enemies that slipped out of a locked room are put back
const CONTAINMENT_INTERVAL: float = 0.5

const GROUP: StringName = &"room_director"

signal room_entered(room: FloorPlan.Room)
signal room_locked(room: FloorPlan.Room)
signal room_cleared(room: FloorPlan.Room)

func _ready() -> void:
	add_to_group(GROUP)
	# the floor-ready signal is wired in the scene so the first floor isn't missed
	enemy_spawner.enemy_spawned.connect(_on_enemy_spawned)

## enemies that turn up mid-fight (splitter children, summons) have to die too
func _on_enemy_spawned(enemy: Enemy) -> void:
	if active_room != null and !wave.has(enemy):
		wave.append(enemy)

func _on_floor_ready() -> void:
	plan = spawn_positions.plan
	cleared.clear()
	active_room = null
	remove_barrier()
	wave.clear()
	waves_left = 0
	is_wave_pending = false
	# rooms without a fight count as cleared from the start
	for room in plan.rooms:
		if !room.is_fight():
			cleared[room.id] = true
	build_spike_fields()
	seal_vaults()

func seal_vaults() -> void:
	for door in vault_doors:
		if is_instance_valid(door):
			door.queue_free()
	vault_doors.clear()
	for room in plan.get_rooms_of_type(FloorPlan.RoomType.VAULT):
		var door := VaultDoor.create(room, self)
		vault_doors.append(door)
		get_parent().add_child.call_deferred(door)

func build_spike_fields() -> void:
	for field in spike_fields:
		if is_instance_valid(field):
			field.queue_free()
	spike_fields.clear()
	for room in plan.rooms:
		if !room.spikes.is_empty():
			var field := SpikeField.create(room, self)
			spike_fields.append(field)
			get_parent().add_child.call_deferred(field)

func is_cleared(room: FloorPlan.Room) -> bool:
	return cleared.has(room.id)

## the room a world position is in, null in corridors
func get_room_at(position: Vector2) -> FloorPlan.Room:
	if plan == null: return null
	return plan.get_room_at(SpawnPositions.world_to_tile(position))

func _physics_process(delta: float) -> void:
	if plan == null: return
	if active_room != null:
		containment_timer -= delta
		if containment_timer <= 0.0:
			containment_timer = CONTAINMENT_INTERVAL
			keep_enemies_inside()
	if active_room == null:
		check_for_entry()
	elif !is_wave_pending and wave.all(func(e): return !is_instance_valid(e)):
		if waves_left > 0:
			start_next_wave()
		else:
			clear_room(active_room)

## a fight room locks once a living player is properly inside it
func check_for_entry() -> void:
	for player in PlayerRegistry.get_living_players():
		var tile: Vector2i = SpawnPositions.world_to_tile(player.global_position)
		var room: FloorPlan.Room = plan.get_room_at(tile)
		if room == null: continue
		room_entered.emit(room)
		if room.is_fight() and !is_cleared(room) and room.rect.grow(-1).has_point(tile):
			lock_room(room)
			return

## an enemy outside the locked room could never be reached, and the room
## would stay locked forever; e.g. a splitter child spawned in a door's wall
## and pushed out into the corridor. Put any such enemy back inside.
func keep_enemies_inside() -> void:
	for enemy in wave:
		if !is_instance_valid(enemy) or !enemy.is_inside_tree(): continue
		if !active_room.has_tile(SpawnPositions.world_to_tile(enemy.global_position)):
			enemy.global_position = spawn_positions.get_random_position_in_room(active_room)

func lock_room(room: FloorPlan.Room) -> void:
	active_room = room
	waves_left = get_wave_count(room)
	# teammates still in the corridor get pulled in rather than locked out
	for player in PlayerRegistry.players:
		if is_instance_valid(player) and !room.rect.has_point(SpawnPositions.world_to_tile(player.global_position)):
			player.global_position = spawn_positions.get_random_position_in_room(room)
	level_generator.set_blocked(room.doors, true)
	barrier = DoorBarrier.create(room.doors)
	get_parent().add_child(barrier)
	DamageNumbers.display_text("LOCKED", SpawnPositions.tile_to_world(room.get_center()) + Vector2(0, -20), Color("#f66"))
	GameFeel.shake(0.3)
	Audio.play(&"door_lock")
	room_locked.emit(room)
	start_next_wave()

func get_wave_count(room: FloorPlan.Room) -> int:
	if room.type == FloorPlan.RoomType.BOSS:
		return 1
	return get_base_wave_count(room) + SaveData.get_debt_extra_waves()

func get_base_wave_count(room: FloorPlan.Room) -> int:
	match room.type:
		FloorPlan.RoomType.BOSS:
			return 1
		FloorPlan.RoomType.ELITE:
			return 2
		FloorPlan.RoomType.EXIT:
			return 3
	@warning_ignore("integer_division")
	return mini(2 + (RunState.current_floor - 1) / 3, 4)

func get_wave_budget(room: FloorPlan.Room, wave_index: int) -> int:
	var budget: int = base_budget + budget_per_floor * (RunState.current_floor - 1) + budget_per_wave * wave_index
	if room.type in [FloorPlan.RoomType.EXIT, FloorPlan.RoomType.BOSS]:
		budget = roundi(budget * 1.3)
	return roundi(budget * FloorEvent.wave_multiplier(RunState.floor_event))

## elite rooms always have one, the exit room's last wave is led by one
func get_wave_elites(room: FloorPlan.Room) -> int:
	match room.type:
		FloorPlan.RoomType.ELITE:
			return 1
		FloorPlan.RoomType.EXIT, FloorPlan.RoomType.BOSS:
			return 1 if waves_left == 1 else 0
	return 0

func start_next_wave() -> void:
	is_wave_pending = true
	var room: FloorPlan.Room = active_room
	await get_tree().create_timer(wave_gap, false).timeout
	if active_room != room: return
	var index: int = get_wave_count(room) - waves_left
	# anything still alive (summons, splitter children) stays part of the fight
	var survivors: Array[Enemy] = wave.filter(func(e): return is_instance_valid(e))
	if room.type == FloorPlan.RoomType.BOSS:
		survivors.append(spawn_boss(room))
	else:
		survivors.append_array(enemy_spawner.spawn_room_wave(room, get_wave_budget(room, index), get_wave_elites(room)))
	wave = survivors
	waves_left -= 1
	is_wave_pending = false

## each act's boss comes from its biome
static func get_boss_name(act: int) -> String:
	return Biome.BOSS_NAME[Biome.for_act(act)]

func spawn_boss(room: FloorPlan.Room) -> Enemy:
	boss = Biome.BOSS[Biome.current()].instantiate()
	boss.spawner = enemy_spawner
	boss.spawn_positions = spawn_positions
	boss.room = room
	enemy_spawner.scale_enemy_for_floor(boss)
	var center: Vector2 = SpawnPositions.tile_to_world(room.get_center())
	# appear on the far side of the room from the players
	var players: Array = PlayerRegistry.get_living_players()
	var away: Vector2 = Vector2.ZERO
	if !players.is_empty():
		away = (center - players[0].global_position).normalized() * room.rect.size.x * SpawnPositions.TILE_SIZE * 0.25
	enemy_spawner.spawn_extra_enemy(boss, center + away)
	get_parent().add_child(BossBar.create(boss))
	DamageNumbers.display_text(boss.boss_name, boss.global_position + Vector2(0, -40), Color("#fbb954"))
	GameFeel.shake(0.6)
	Audio.play(&"boss_intro")
	Audio.play_music(&"boss")
	return boss

func clear_room(room: FloorPlan.Room) -> void:
	cleared[room.id] = true
	RunState.rooms_cleared += 1
	active_room = null
	wave.clear()
	level_generator.set_blocked(room.doors, false)
	remove_barrier()
	var center: Vector2 = SpawnPositions.tile_to_world(room.get_center())
	DamageNumbers.display_text("CLEARED", center + Vector2(0, -20), Color("#9be35a"))
	if room.type == FloorPlan.RoomType.BOSS:
		Audio.play(&"boss_die")
		Audio.play_music(Audio.get_floor_track())
	else:
		Audio.play(&"room_clear")
	drop_reward(room, center)
	feed_piggy_banks()
	room_cleared.emit(room)

## every Piggy Bank in anyone's backpack saves up a little per room
func feed_piggy_banks() -> void:
	for player in PlayerRegistry.players:
		if !is_instance_valid(player) or player.backpack == null: continue
		for item in player.backpack.items:
			if item.data.special == &"piggy_bank":
				item.stored_coupons += PIGGY_BANK_PER_ROOM
				DamageNumbers.display_text("+%d PIGGY" % PIGGY_BANK_PER_ROOM, player.global_position + Vector2(0, -24), Color("#d77bba"))

func remove_barrier() -> void:
	if is_instance_valid(barrier):
		barrier.queue_free()
	barrier = null

func drop_reward(room: FloorPlan.Room, at: Vector2) -> void:
	var coupons: int = 2 + RunState.current_floor
	if room.type == FloorPlan.RoomType.ELITE:
		coupons *= 2
	elif room.type == FloorPlan.RoomType.BOSS:
		coupons = 10 + 2 * RunState.current_floor
	coupons = roundi(coupons * FloorEvent.coupon_multiplier(RunState.floor_event))
	var parent: Node = get_parent()
	if room.type == FloorPlan.RoomType.BOSS:
		var legendary := ItemPickup.create(Catalog.roll_found_of_rarity(ItemData.Rarity.LEGENDARY))
		parent.add_child.call_deferred(legendary)
		legendary.position = at + Vector2(0, 20)
		DamageNumbers.display_text("ACT %d CLEAR" % (RunState.get_act() + 1), at + Vector2(0, -36), Color("#fbb954"))
	for i in coupons:
		var coupon := Pickup.create(Pickup.Kind.COUPON, 1, RunState.add_coupons)
		parent.add_child.call_deferred(coupon)
		coupon.position = at
	# elite rooms and bosses always leave a key for a vault
	if room.type in [FloorPlan.RoomType.ELITE, FloorPlan.RoomType.BOSS]:
		var key := Pickup.create(Pickup.Kind.KEY, 1, Callable())
		parent.add_child.call_deferred(key)
		key.position = at + Vector2(16, 0)
	var hearts: bool = FloorEvent.has_hearts(RunState.floor_event)
	if hearts and (room.type == FloorPlan.RoomType.ELITE or randf() < heart_chance * SaveData.get_debt_heart_multiplier()):
		var heart := Pickup.create(Pickup.Kind.HEART, 1, Callable())
		parent.add_child.call_deferred(heart)
		heart.position = at + Vector2(-16, 0)
	var lucky: bool = FloorEvent.has_better_items(RunState.floor_event)
	var item_chance: float = FloorEvent.item_chance(RunState.floor_event, combat_item_chance)
	var gets_item: bool = room.type == FloorPlan.RoomType.ELITE or (room.type == FloorPlan.RoomType.COMBAT and randf() < item_chance)
	if gets_item:
		# lucky days and inspections roll rarity like an elite drop
		var item := ItemPickup.create(Catalog.roll_found(room.type == FloorPlan.RoomType.ELITE or lucky))
		parent.add_child.call_deferred(item)
		item.position = at

func get_cleared_count() -> int:
	return plan.rooms.filter(func(r: FloorPlan.Room): return r.is_fight() and is_cleared(r)).size() if plan != null else 0

func get_fight_count() -> int:
	return plan.rooms.filter(func(r: FloorPlan.Room): return r.is_fight()).size() if plan != null else 0
