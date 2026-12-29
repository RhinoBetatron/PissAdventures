class_name Player extends CharacterBody2D

@export var stats: PlayerStats
@export var controller: PlayerController
@export var sprite: Sprite2D
@export var hitbox: HitboxComponent
@export var spawn_positions: SpawnPositions
@export var weapon_slot: Node2D
## who this player is playing; the selected character if left empty
@export var character: CharacterData

@export_group("Dash")
@export var dash_speed: float = 160.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 1.0
@export var afterimage_interval: float = 0.03
## Snow Globe freeze, see freeze_nearby_enemies()
const SNOW_GLOBE_RADIUS: float = 56.0
const SNOW_GLOBE_TIME: float = 0.8

@export_group("Co-op")
@export var revive_time: float = 3.0
@export var revive_distance: float = 20.0
@export var downed_speed_multiplier: float = 0.3
@export var revive_invincibility: float = 1.5

const FRAMES_PER_ROW: int = 8
const FRAME_SIZE: int = 16
const DOWNED_FRAME: int = 7
## found items you can carry before packing them
const STASH_SIZE: int = 8

var is_attacking: bool = false
var alive: bool = true
var active: bool = true

var is_moving: bool = false
var weapon_manager: WeaponManager
var backpack: Backpack
## found items waiting to be packed into the backpack
var stash: Array[InventoryItem] = []
## the first weapon in the backpack
var weapon: Weapon:
	get: return weapon_manager.get_primary() if weapon_manager != null else null
## row of the character's sprite sheet in use
var color_row: int = 0
## max health bonus currently added on top of the base
var applied_bonus_health: int = 0
## down but not out: crawls, can't shoot, can be revived by a teammate
var is_downed: bool = false
var revive_progress: float = 0.0
var revive_ring: ReviveRing

var is_dashing: bool = false
var is_dash_ready: bool = true
var dash_direction: Vector2 = Vector2.ZERO

signal on_death
signal dashed
signal downed
signal revived
signal stats_changed
signal stash_changed

func _ready() -> void:
	PlayerRegistry.register(self)
	if stats == null:
		stats = PlayerStats.new()
		add_child(stats)
	if character == null:
		character = Catalog.get_selected_character()
	ensure_weapon_manager()
	backpack = character.create_backpack()
	for item in backpack.items:
		SaveData.mark_seen("item:" + item.data.id)
	backpack.changed.connect(refresh_stats)
	refresh_stats()
	apply_color_row()
	revive_ring = ReviveRing.new()
	add_child(revive_ring)
	spawn_positions.is_ready.connect(move_player_to_spawnable_position)
	hitbox.damaged.connect(_on_damaged)

func _physics_process(delta: float) -> void:
	if active:
		if is_dashing:
			velocity = dash_direction * dash_speed
		else:
			handle_movement(delta)
		if is_downed:
			velocity *= downed_speed_multiplier
			update_revive(delta)
		apply_tether()
		point_weapon()
		move_and_slide()

func _process(_delta: float) -> void:
	read_input()
	animate()

func handle_movement(delta: float) -> void:
	velocity = controller.get_velocity(delta, stats.move_speed)

## continuous input is polled from this player's controller so several
## players on different devices never read each other's input
func read_input() -> void:
	if !alive and !is_downed:
		is_attacking = false
		is_moving = false
		return
	is_attacking = alive and controller.is_attack_held()
	var direction: Vector2 = controller.get_direction()
	is_moving = direction != Vector2.ZERO
	if direction.x < 0.0:
		sprite.flip_h = true
	elif direction.x > 0.0:
		sprite.flip_h = false

func _input(event: InputEvent) -> void:
	if alive and controller.is_dash_event(event):
		try_dash()

## world position this player is aiming at
func get_aim_position() -> Vector2:
	var origin: Vector2 = weapon_slot.global_position
	return origin + controller.get_aim_direction(origin, get_global_mouse_position()) * 100.0

func try_dash() -> void:
	if !is_dash_ready or is_dashing or !active or !alive: return
	var direction: Vector2 = controller.get_direction()
	if direction == Vector2.ZERO:
		direction = global_position.direction_to(get_aim_position())
	if direction == Vector2.ZERO:
		direction = Vector2.LEFT if sprite.flip_h else Vector2.RIGHT
	dash(direction)

func dash(direction: Vector2) -> void:
	is_dashing = true
	is_dash_ready = false
	dash_direction = direction.normalized()
	hitbox.is_intangible = true
	dashed.emit()
	Audio.play(&"dash")
	if has_special(&"snow_globe"):
		freeze_nearby_enemies()
	spawn_afterimages()
	await get_tree().create_timer(dash_duration, false).timeout
	is_dashing = false
	hitbox.is_intangible = false
	await get_tree().create_timer(maxf(dash_cooldown - dash_duration, 0.0), false).timeout
	is_dash_ready = true

func has_special(special: StringName) -> bool:
	return backpack != null and backpack.items.any(func(i: InventoryItem): return i.data.special == special)

## Snow Globe: enemies close by when you dash stop for a moment
func freeze_nearby_enemies() -> void:
	for enemy in EnemyStore.enemies.keys():
		if is_instance_valid(enemy) and enemy.global_position.distance_to(global_position) < SNOW_GLOBE_RADIUS:
			enemy.freeze(SNOW_GLOBE_TIME)

func spawn_afterimages() -> void:
	while is_dashing:
		var ghost := Sprite2D.new()
		ghost.texture = sprite.texture
		# same crop as the sprite, or the ghost shows every character's row
		ghost.region_enabled = sprite.region_enabled
		ghost.region_rect = sprite.region_rect
		ghost.hframes = sprite.hframes
		ghost.vframes = sprite.vframes
		ghost.frame = sprite.frame
		ghost.flip_h = sprite.flip_h
		ghost.offset = sprite.offset
		ghost.modulate = Color(1.0, 1.0, 1.0, 0.5)
		ghost.z_index = z_index - 1
		get_parent().add_child(ghost)
		ghost.global_position = sprite.global_position
		var tween: Tween = ghost.create_tween()
		tween.tween_property(ghost, "modulate:a", 0.0, 0.2)
		tween.tween_callback(ghost.queue_free)
		await get_tree().create_timer(afterimage_interval, false).timeout

func _on_damaged(amount: int, _is_critical: bool, attack: Attack) -> void:
	Audio.play(&"player_hurt")
	if is_instance_valid(attack):
		var source: Enemy = Enemy.find_owner(attack)
		if source != null:
			source.dealt_damage.emit(amount)
	GameFeel.shake(0.4)
	GameFeel.hit_stop(0.05)

func animate() -> void:
	if active:
		if alive:
			if is_moving:
				$BodyAnimator.play(&"walk")
			else:
				$BodyAnimator.play(&"idle")
		elif is_downed:
			$BodyAnimator.stop()
			sprite.frame = DOWNED_FRAME
		else:
			if $BodyAnimator.current_animation != &"die":
				$BodyAnimator.play(&"die")

#region Backpack
## players added from code (co-op, tests) get their weapon slot made here
func ensure_weapon_manager() -> void:
	if weapon_slot == null:
		weapon_slot = Node2D.new()
		weapon_slot.name = "WeaponSlot"
		weapon_slot.position = Vector2(0, -7)
		add_child(weapon_slot)
	if weapon_manager == null:
		for child in weapon_slot.get_children():
			if child is WeaponManager:
				weapon_manager = child
	if weapon_manager == null:
		var manager := WeaponManager.new()
		manager.name = "WeaponManager"
		manager.player = self
		weapon_slot.add_child(manager)

## recalculates everything the backpack and character give this player
func refresh_stats() -> void:
	var result: Backpack.Result = backpack.compute()
	for modifier in character.modifiers:
		result.player_mods.add(modifier)
	stats.apply(result.player_mods)
	set_bonus_health(stats.bonus_max_health)
	weapon_manager.sync(result)
	stats_changed.emit()

## an item found during the run: a weapon you already carry levels up
## straight away, anything else waits in the stash until you pack it
func receive_item(item: InventoryItem) -> void:
	RunState.items_found += 1
	SaveData.mark_seen("item:" + item.data.id)
	if use_instant_item(item):
		return
	if item.is_weapon():
		var target: InventoryItem = backpack.find_merge_target(item)
		if target != null:
			target.merge(item)
			backpack.changed.emit()
			DamageNumbers.display_text(target.get_display_name(), global_position + Vector2(0, -16), Color("#7cf"))
			return
	if add_to_stash(item):
		DamageNumbers.display_text("+ " + item.get_display_name(), global_position + Vector2(0, -16), ItemData.RARITY_HIGHLIGHT[item.rarity].lightened(0.3))
	else:
		RunState.add_coupons(item.get_sell_value())
		DamageNumbers.display_text("STASH FULL: +%d COUPONS" % item.get_sell_value(), global_position + Vector2(0, -16), Color("#9be35a"))

## items like the Fanny Pack work the moment you get them and never take
## up space; returns true if `item` was one of those
func use_instant_item(item: InventoryItem) -> bool:
	if !ItemData.INSTANT_SPECIALS.has(item.data.special): return false
	match item.data.special:
		&"extra_row":
			if backpack.height < backpack.get_max_height():
				backpack.height += 1
				backpack.changed.emit()
				DamageNumbers.display_text("+1 BACKPACK ROW", global_position + Vector2(0, -16), Color("#7cf"))
			else:
				RunState.add_coupons(item.get_sell_value())
				DamageNumbers.display_text("NO ROOM FOR MORE: +%d COUPONS" % item.get_sell_value(), global_position + Vector2(0, -16), Color("#9be35a"))
	Audio.play(&"item_pickup")
	return true

## false if the stash is already full
func add_to_stash(item: InventoryItem, at: int = -1) -> bool:
	if stash.size() >= STASH_SIZE: return false
	if at < 0 or at > stash.size():
		stash.append(item)
	else:
		stash.insert(at, item)
	stash_changed.emit()
	return true

func take_from_stash(item: InventoryItem) -> void:
	stash.erase(item)
	stash_changed.emit()

## gaining max health heals by the same amount, losing it caps your health
func set_bonus_health(bonus: int) -> void:
	var difference: int = bonus - applied_bonus_health
	if difference == 0: return
	applied_bonus_health = bonus
	var health: HealthComponent = hitbox.health_component
	health.MAX_HEALTH += difference
	health.health = clampf(health.health + maxi(difference, 0), 1.0 if health.health > 0.0 else 0.0, health.MAX_HEALTH)
	if is_instance_valid(health.health_bar):
		health.health_bar.max_value = health.MAX_HEALTH
		health.health_bar.damage_bar.max_value = health.MAX_HEALTH
		health.health_bar._set_health(health.health)
#endregion

## limits the sprite sheet to this character's row, so the existing
## animations (frames 0-7) work for every character
func apply_color_row() -> void:
	color_row = character.sprite_row
	sprite.texture = character.sprite_sheet
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0, color_row * FRAME_SIZE, FRAMES_PER_ROW * FRAME_SIZE, FRAME_SIZE)
	sprite.hframes = FRAMES_PER_ROW
	sprite.vframes = 1

## soft leash: stops moving further away from the rest of the group
func apply_tether() -> void:
	var center: Vector2 = PlayerRegistry.get_group_center(self)
	if center == global_position: return
	var offset: Vector2 = global_position - center
	if offset.length() > PlayerRegistry.tether_radius:
		var outward: Vector2 = offset.normalized()
		var outward_speed: float = velocity.dot(outward)
		if outward_speed > 0.0:
			velocity -= outward * outward_speed

func move_player_to_spawnable_position() -> void:
	var leader: Player = PlayerRegistry.players[0] if !PlayerRegistry.players.is_empty() else self
	if leader == self:
		global_position = spawn_positions.get_player_spawn_position()
	else:
		# the rest of the group spawns next to the first player
		var index: int = PlayerRegistry.players.find(self)
		global_position = spawn_positions.get_spawn_position_near(leader.global_position + Vector2(12 * index, 0))

func point_weapon() -> void:
	if active:
		weapon_slot.rotation = (get_aim_position() - weapon_slot.global_position).angle()

func emit_death_signal() -> void:
	on_death.emit()
	active = false

func die() -> void:
	if alive:
		alive = false
		# with teammates still standing you go down instead of dying
		if !PlayerRegistry.get_living_players().is_empty():
			go_down()
		else:
			PlayerRegistry.down_all_players()

func go_down() -> void:
	is_downed = true
	revive_progress = 0.0
	is_dashing = false
	sprite.modulate = Color(0.6, 0.6, 0.6)
	DamageNumbers.display_text("DOWN", global_position + Vector2(0, -18), Color("#f66"))
	Audio.play(&"player_die")
	downed.emit()

## called when the whole team is down: downed players die for real
func finish_dying() -> void:
	is_downed = false
	sprite.modulate = Color.WHITE

func update_revive(delta: float) -> void:
	var rescuer_near: bool = PlayerRegistry.get_living_players().any(
		func(p: Player): return p.global_position.distance_to(global_position) < revive_distance)
	if rescuer_near:
		revive_progress += delta
	else:
		revive_progress = maxf(revive_progress - delta, 0.0)
	revive_ring.progress = revive_progress / revive_time
	if revive_progress >= revive_time:
		revive()

func revive() -> void:
	Audio.play(&"revive")
	is_downed = false
	alive = true
	revive_progress = 0.0
	revive_ring.progress = 0.0
	sprite.modulate = Color.WHITE
	var health: HealthComponent = hitbox.health_component
	health.health = 0.0
	health.heal(health.MAX_HEALTH * 0.5)
	hitbox.is_dead = false
	hitbox.i_frame_duration = revive_invincibility
	hitbox.set_invincible()
	hitbox.i_frame_duration = 0.25
	DamageNumbers.display_text("REVIVED", global_position + Vector2(0, -18), Color("#6f6"))
	revived.emit()
