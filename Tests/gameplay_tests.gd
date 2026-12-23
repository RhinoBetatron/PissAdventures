extends Node2D
## Headless integration tests that run against the real main scene. Run with:
## godot --headless --path . res://Tests/gameplay_tests.tscn

const MAIN := preload("res://Scenes/Misc/main.tscn")
const BLOB := preload("res://Scenes/Entities/Enemies/blob.tscn")
const NINJA := preload("res://Scenes/Attacks/ninja_star_attack.tscn")
const ENEMY_PROJ := preload("res://Scenes/Attacks/EnemyAttacks/enemy_projectile_attack.tscn")

var failures: int = 0
var main: Node

func _ready() -> void:
	await run("dash moves fast, is intangible, then cools down", test_dash)
	await run("projectile hits knock enemies back", test_knockback)
	await run("player damage shakes the screen", test_player_damage_shake)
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
