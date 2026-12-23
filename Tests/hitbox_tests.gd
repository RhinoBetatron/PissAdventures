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

var failures: int = 0
var arena: Node2D

func _ready() -> void:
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
	# first hit 15, second hit 15 * 1.5 = 22
	return after_first == 85 and hp(b) == 63
