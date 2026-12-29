extends Node2D
## Headless hitbox regression tests. Run with:
## godot --headless --path . res://Tests/hitbox_tests.tscn

const BLOB := preload("res://Scenes/Entities/Enemies/blob.tscn")
const PENCIL := preload("res://Scenes/Attacks/pencil_attack.tscn")
const NINJA := preload("res://Scenes/Attacks/ninja_star_attack.tscn")
const SNIPER := preload("res://Scenes/Attacks/sniper_attack.tscn")
const FISH := preload("res://Scenes/Attacks/fish_attack.tscn")
const BEE := preload("res://Scenes/Attacks/homing_bee_attack.tscn")
const ENEMY_PROJ := preload("res://Scenes/Attacks/EnemyAttacks/enemy_projectile_attack.tscn")
const HITBOX := preload("res://Scenes/Components/hitbox_component.tscn")
const FROGGY := preload("res://Scenes/Entities/Enemies/froggy.tscn")
const BLOB_BOT := preload("res://Scenes/Entities/Enemies/blob_bot.tscn")

var failures: int = 0
var arena: Node2D

func _ready() -> void:
	# never touch the real save file
	SaveData.persist = false
	SaveData.wipe()
	await run("projectile aimed at feet hits the hurtbox", test_feet_shot)
	await run("pierce hits each enemy exactly once", test_pierce)
	await run("overkill only kills once", test_overkill)
	await run("enemy projectile ignores enemies, hits player once", test_enemy_projectile)
	await run("sniper pierce stops after pierce count", test_sniper_pierce)
	await run("projectile is destroyed by a wall", test_wall)
	await run("ricochet bounces off a wall", test_wall_ricochet)
	await run("fish sticks on enemy hit and splashes", test_fish)
	await run("homing bee turns onto a target", test_homing)
	await run("ricochet off an enemy retargets the next", test_enemy_ricochet)
	await run("duct tape splits projectiles on walls", test_duct_tape)
	await run("expired coupon crits splash nearby enemies", test_crit_splash)
	await run("price tag makes later hits deal more", test_price_tag)
	await run("froggy can't be hit mid-hop, can be on the ground", test_froggy_airborne)
	await run("blob bot armour halves damage from the front only", test_blob_bot_armour)
	await run("sniper shots hit an enemy pressed right up against the muzzle", test_sniper_point_blank)
	await run("a sniper shot starting inside one enemy still pierces on to the next", test_sniper_point_blank_pierce)
	await run("weak hits into armour still do at least 1 damage", test_minimum_damage)
	await run("shielded elites absorb damage with their shield", test_elite_shield)
	await run("splitter elites split into two on death", test_elite_splitter)
	await run("regenerating elites heal over time", test_elite_regen)
	await run("elites are bigger and give double xp", test_elite_basics)
	await run("vampiric elites heal from the damage they deal", test_elite_vampiric)
	await run("haunted elites come back as a ghost that fades", test_elite_haunted)
	print("RESULT: %s (%d failures)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures else 0)

func run(name: String, test: Callable) -> void:
	arena = Node2D.new()
	add_child(arena)
	EnemyStore.reset()
	var ok: bool = await test.call()
	print(("  ok   " if ok else "  FAIL ") + name)
	if !ok: failures += 1
	arena.queue_free()
	await frames(2)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func blob(pos: Vector2) -> Enemy:
	var b: Enemy = BLOB.instantiate()
	arena.add_child(b)
	b.global_position = pos
	b.set_physics_process(false)
	b.get_node("StateMachine").process_mode = Node.PROCESS_MODE_DISABLED
	EnemyStore.enemies[b] = pos
	return b

func hp(e: Node) -> float:
	return e.get_node("HealthComponent").health

func shoot(scene: PackedScene, from: Vector2, to: Vector2, bonus_damage: float = 0.0) -> RangedAttack:
	var a: RangedAttack = scene.instantiate()
	a.rotation = (to - from).angle()
	a.global_position = from
	a.set_damage(bonus_damage)
	a.set_crit_modifier(2.0)
	return a

func test_feet_shot() -> bool:
	var b := blob(Vector2(300, 0))
	var a := shoot(PENCIL, Vector2(250, 0), b.global_position, 10)
	arena.add_child(a)
	await frames(30)
	return hp(b) < 100

func test_pierce() -> bool:
	var bs := [blob(Vector2(300, 0)), blob(Vector2(340, 0)), blob(Vector2(380, 0))]
	var a := shoot(NINJA, Vector2(250, -3), Vector2(400, -3))
	a.pierce_count = 2
	arena.add_child(a)
	await frames(90)
	for b in bs:
		if hp(b) != 85: return false
	return true

func test_overkill() -> bool:
	var b := blob(Vector2(300, 0))
	b.get_node("HealthComponent").health = 1
	var deaths := [0]
	b._die.connect(func(_xp): deaths[0] += 1)
	for i in 5:
		arena.add_child(shoot(NINJA, Vector2(280, -3), Vector2(300, -3)))
	await frames(30)
	return deaths[0] == 1

func test_enemy_projectile() -> bool:
	var b := blob(Vector2(300, 0))
	var player_node := Node2D.new()
	arena.add_child(player_node)
	player_node.global_position = Vector2(400, 0)
	var health := HealthComponent.new()
	health.MAX_HEALTH = 100
	player_node.add_child(health)
	var hitbox: HitboxComponent = HITBOX.instantiate()
	hitbox.health_component = health
	hitbox.has_damage_numbers = false
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	shape.shape.radius = 5
	hitbox.add_child(shape)
	player_node.add_child(hitbox)
	hitbox.collision_layer = CollisionLayers.PLAYER_HURTBOX
	var a := shoot(ENEMY_PROJ, Vector2(250, -3), Vector2(400, -3))
	arena.add_child(a)
	await frames(150)
	return hp(b) == 100 and health.health == 90

func test_sniper_pierce() -> bool:
	var bs := [blob(Vector2(300, 0)), blob(Vector2(340, 0)), blob(Vector2(380, 0))]
	var a := shoot(SNIPER, Vector2(250, -3), Vector2(400, -3))
	a.pierce_count = 1
	arena.add_child(a)
	await frames(30)
	var hit := func(b): return !is_instance_valid(b) or hp(b) < 100
	return hit.call(bs[0]) and hit.call(bs[1]) and hp(bs[2]) == 100

func test_sniper_point_blank() -> bool:
	var b := blob(Vector2(300, 0))
	# the muzzle is already inside the blob's hurtbox
	arena.add_child(shoot(SNIPER, Vector2(300, -4), Vector2(400, -4)))
	await frames(10)
	return !is_instance_valid(b) or hp(b) < 100

func test_sniper_point_blank_pierce() -> bool:
	var near := blob(Vector2(300, 0))
	var far := blob(Vector2(360, 0))
	var a := shoot(SNIPER, Vector2(301, -4), Vector2(400, -4))
	a.pierce_count = 1
	arena.add_child(a)
	await frames(20)
	var hit := func(e): return !is_instance_valid(e) or hp(e) < 100
	# exactly one hit each: the near one isn't hit twice
	return hit.call(near) and hit.call(far) and (!is_instance_valid(near) or hp(near) >= 100 - a.damage * 2)

func wall(x: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = CollisionLayers.TERRAIN
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(16, 200)
	body.add_child(shape)
	arena.add_child(body)
	body.global_position = Vector2(x, 0)

func test_wall() -> bool:
	wall(600)
	var a := shoot(NINJA, Vector2(500, 0), Vector2(700, 0))
	arena.add_child(a)
	await frames(60)
	return !is_instance_valid(a)

func test_wall_ricochet() -> bool:
	wall(600)
	var a := shoot(NINJA, Vector2(500, 0), Vector2(700, 0))
	a.ricochet_count = 1
	arena.add_child(a)
	await frames(60)
	return is_instance_valid(a) and a.global_position.x < 590 and a.directional_speed.x < 0

func test_fish() -> bool:
	var b := blob(Vector2(300, 0))
	var a: FishAttack = shoot(FISH, Vector2(285, -3), Vector2(300, -3))
	arena.add_child(a)
	await frames(10)
	return is_instance_valid(a) and a.is_static and hp(b) <= 80

func test_homing() -> bool:
	var b := blob(Vector2(330, 0))
	var a := shoot(BEE, Vector2(300, 0), Vector2(300, -100), 10)
	arena.add_child(a)
	await frames(240)
	return hp(b) < 100

func test_enemy_ricochet() -> bool:
	var first := blob(Vector2(300, 0))
	var second := blob(Vector2(300, 60))
	var a := shoot(NINJA, Vector2(250, -3), Vector2(300, -3))
	a.ricochet_count = 1
	arena.add_child(a)
	await frames(90)
	return hp(first) == 85 and hp(second) == 85

func count_projectiles() -> int:
	return arena.get_children().filter(func(n): return n is ProjectileAttack and !n.is_queued_for_deletion()).size()

func test_duct_tape() -> bool:
	wall(600)
	var a: ProjectileAttack = shoot(NINJA, Vector2(500, 0), Vector2(700, 0))
	a.wall_split_count = 3
	arena.add_child(a)
	await frames(45)
	var fragments: Array = arena.get_children().filter(func(n): return n is ProjectileAttack and n.is_fragment)
	# fragments fly back away from the wall
	return fragments.size() == 3 and fragments.all(func(f): return f.directional_speed.x < 0)

func test_crit_splash() -> bool:
	var target := blob(Vector2(300, 0))
	var bystander := blob(Vector2(300, 12))
	var a := shoot(NINJA, Vector2(280, -3), Vector2(300, -3))
	a.crit_chance = 1.0
	a.crit_explosion_ratio = 0.5
	arena.add_child(a)
	await frames(20)
	# target takes the 30 crit, bystander gets 50% of that from the splash
	return hp(target) == 70 and hp(bystander) == 85

func test_price_tag() -> bool:
	var b := blob(Vector2(300, 0))
	var tagger := shoot(NINJA, Vector2(280, -3), Vector2(300, -3))
	tagger.price_tag_bonus = 0.5
	arena.add_child(tagger)
	await frames(20)
	var after_first: float = hp(b)
	arena.add_child(shoot(NINJA, Vector2(280, -3), Vector2(300, -3)))
	await frames(20)
	# first hit 15, second hit 15 * 1.5 = 22.5, rounded to 23
	return after_first == 85 and hp(b) == 62

func enemy(scene: PackedScene, pos: Vector2, affix: int = -1) -> Enemy:
	var e: Enemy = scene.instantiate()
	if affix >= 0:
		var elite := EliteAffix.new()
		elite.affix = affix
		var spawner := EnemySpawner.new()
		arena.add_child(spawner)
		elite.spawner = spawner
		e.add_child(elite)
	arena.add_child(e)
	e.global_position = pos
	var machine: Node = e.get_node_or_null("StateMachine")
	if machine != null:
		machine.process_mode = Node.PROCESS_MODE_DISABLED
	EnemyStore.enemies[e] = pos
	return e

func test_froggy_airborne() -> bool:
	var f: Froggy = enemy(FROGGY, Vector2(300, 0))
	f.set_physics_process(false)
	f.start_hop()
	arena.add_child(shoot(NINJA, Vector2(280, -4), Vector2(300, -4)))
	await frames(20)
	var dodged: bool = hp(f) == 80
	f.land()
	arena.add_child(shoot(NINJA, Vector2(280, -4), Vector2(300, -4)))
	await frames(20)
	return dodged and hp(f) == 65

func test_blob_bot_armour() -> bool:
	var bot: BlobBot = enemy(BLOB_BOT, Vector2(300, 0))
	bot.set_process(false)
	bot.facing = Vector2.LEFT
	# from the left, flying right: straight into its face
	arena.add_child(shoot(NINJA, Vector2(270, -6), Vector2(300, -6)))
	await frames(20)
	var front: float = 300 - hp(bot)
	# from the right, flying left: into its back
	arena.add_child(shoot(NINJA, Vector2(330, -6), Vector2(300, -6)))
	await frames(20)
	var back: float = 300 - hp(bot) - front
	# 15 * 0.5 = 7.5, rounded to 8
	return front == 8 and back == 15

func test_minimum_damage() -> bool:
	var bot: BlobBot = enemy(BLOB_BOT, Vector2(300, 0))
	bot.set_process(false)
	bot.facing = Vector2.LEFT
	# a pencil-strength hit: 11 * 0.1 = 1.1, halved by the armour to 0.55
	var weak := shoot(NINJA, Vector2(270, -6), Vector2(300, -6))
	weak.damage = 11
	weak.damage_coefficient = 0.1
	arena.add_child(weak)
	await frames(20)
	return 300 - hp(bot) == 1

func test_elite_shield() -> bool:
	var b: Enemy = enemy(BLOB, Vector2(300, 0), EliteAffix.Affix.SHIELDED)
	var hitbox: HitboxComponent = b.get_node("HitboxComponent")
	arena.add_child(shoot(NINJA, Vector2(270, -4), Vector2(300, -4)))
	await frames(20)
	return hp(b) == 100 and is_equal_approx(hitbox.shield, 35.0)

func test_elite_splitter() -> bool:
	var b: Enemy = enemy(BLOB, Vector2(300, 0), EliteAffix.Affix.SPLITTER)
	var original_id: int = b.get_instance_id()
	b.die()
	await frames(3)
	var children: Array = arena.get_children().filter(func(n): return n is Blob and n.get_instance_id() != original_id)
	return children.size() == 2 and children.all(func(c): return c.get_node("HealthComponent").MAX_HEALTH == 35 and !c.is_elite)

func test_elite_regen() -> bool:
	var b: Enemy = enemy(BLOB, Vector2(300, 0), EliteAffix.Affix.REGENERATING)
	b.get_node("HealthComponent").damage(50)
	await get_tree().create_timer(1.0).timeout
	return hp(b) > 52 and hp(b) < 100

func test_elite_basics() -> bool:
	var b: Enemy = enemy(BLOB, Vector2(300, 0), EliteAffix.Affix.SWIFT)
	var follow: Node = b.get_node("StateMachine/Follow")
	return b.is_elite and b.experience == 30 and b.scale.is_equal_approx(Vector2.ONE * 1.25) and is_equal_approx(follow.move_speed, 12.0 * 1.6)

func test_elite_vampiric() -> bool:
	var b: Enemy = enemy(BLOB, Vector2(300, 0), EliteAffix.Affix.VAMPIRIC)
	b.get_node("HealthComponent").damage(50)
	# its contact attack is a child, so the enemy is found as its owner
	var owner_found: bool = Enemy.find_owner(b.get_node("EnemyAoeAttack")) == b
	b.dealt_damage.emit(5)
	return owner_found and hp(b) == 65

func test_elite_haunted() -> bool:
	var b: Enemy = enemy(BLOB, Vector2(300, 0), EliteAffix.Affix.HAUNTED)
	var original_id: int = b.get_instance_id()
	var affix: EliteAffix = b.get_children().filter(func(n): return n is EliteAffix)[0]
	affix.ghost_time = 0.3
	b.die()
	await frames(3)
	var ghosts: Array = arena.get_children().filter(func(n): return n is Blob and n.get_instance_id() != original_id)
	var ghost_ok: bool = ghosts.size() == 1 and ghosts[0].experience == 0 and ghosts[0].modulate.a < 1.0 and !ghosts[0].is_elite
	await get_tree().create_timer(0.5).timeout
	return ghost_ok and !is_instance_valid(ghosts[0])
