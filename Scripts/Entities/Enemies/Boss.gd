class_name Boss extends Enemy

## The act boss: a huge Blob Bot in a crown. Armoured from the front like its
## little siblings, it takes turns firing bullet rings, charging after a
## warning and calling in blobs. Below half health it gets faster and its
## rings double up.

const BLOB: PackedScene = preload("res://Scenes/Entities/Enemies/blob.tscn")

enum Move {
	RING,
	CHARGE,
	SUMMON,
}

@export var boss_name: String = "THE REGIONAL MANAGER"
@export var move_speed: float = 14.0
@export var charge_speed: float = 150.0
@export var charge_time: float = 0.55
## how long it stands still and flashes before charging
@export var telegraph_time: float = 0.7
## rest between moves
@export var pattern_gap: float = 1.6
@export var ring_bullets: int = 12
@export var summon_count: int = 3
@export var front_damage_multiplier: float = 0.5
@export var front_arc: float = 0.3
@export var turn_speed: float = 1.6
## everything speeds up by this much once it's below half health
@export var enraged_speedup: float = 1.5
@export var idle_frames: int = 4
@export var aggro_frame: int = 4
@export var animation_fps: float = 6.0

const MOVES: Array[Move] = [Move.RING, Move.CHARGE, Move.SUMMON]
## the head sits this far left of the body's middle in the art
const CROWN_OFFSET_X: float = 2.0

var facing: Vector2 = Vector2.LEFT
var is_busy: bool = false
var is_charging: bool = false
var charge_direction: Vector2
var pattern_timer: float
var move_index: int = 0
var is_enraged: bool = false
var speed_factor: float = 1.0
var animation_time: float = 0.0
var health: HealthComponent
## set by the RoomDirector so summons land inside the boss room
var spawner: EnemySpawner
var spawn_positions: SpawnPositions
var room: FloorPlan.Room

signal enraged

func _ready() -> void:
	super()
	health = $HealthComponent
	pattern_timer = pattern_gap

func _process(delta: float) -> void:
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	if target != null and !is_charging:
		var desired: float = global_position.direction_to(target.global_position).angle()
		facing = Vector2.RIGHT.rotated(rotate_toward(facing.angle(), desired, turn_speed * speed_factor * delta))
	# the art faces left; the crown follows the head when it turns
	sprite.flip_h = facing.x > 0.0
	sprite.offset.x = -BlobBot.ART_OFFSET_X if sprite.flip_h else BlobBot.ART_OFFSET_X
	$BodySprite/Crown.position.x = CROWN_OFFSET_X if sprite.flip_h else -CROWN_OFFSET_X
	animation_time += delta
	sprite.frame = aggro_frame if is_busy else int(animation_time * animation_fps) % idle_frames

func _physics_process(delta: float) -> void:
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	if is_charging:
		velocity = charge_direction * charge_speed
	elif is_busy or target == null:
		velocity = Vector2.ZERO
	else:
		velocity = global_position.direction_to(target.global_position) * move_speed * speed_factor
	move_with_knockback(delta)
	if !is_enraged and health.health <= health.MAX_HEALTH * 0.5:
		enrage()
	if !is_busy and target != null:
		pattern_timer -= delta * speed_factor
		if pattern_timer <= 0.0:
			do_next_move()

func do_next_move() -> void:
	var move: Move = MOVES[move_index % MOVES.size()]
	move_index += 1
	is_busy = true
	match move:
		Move.RING:
			await ring()
		Move.CHARGE:
			await charge()
		Move.SUMMON:
			await summon()
	is_busy = false
	pattern_timer = pattern_gap

#region Moves
func ring() -> void:
	await flash(0.4)
	fire_ring(0.0)
	if is_enraged:
		await get_tree().create_timer(0.3, false).timeout
		fire_ring(PI / ring_bullets)

func fire_ring(offset: float) -> void:
	Audio.play(&"enemy_shot", 0.06, 4.0)
	for i in ring_bullets:
		var bullet: Attack = attack_scene.instantiate() as Attack
		bullet.rotation = offset + TAU * i / ring_bullets
		# placed before it enters the tree so its first wall check starts here
		bullet.position = global_position + Vector2(0, -10)
		get_parent().add_child(bullet)

func charge() -> void:
	GameFeel.shake(0.25)
	Audio.play(&"charge")
	await flash(telegraph_time)
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	charge_direction = global_position.direction_to(target.global_position) if target != null else facing
	facing = charge_direction
	is_charging = true
	await get_tree().create_timer(charge_time / speed_factor, false).timeout
	is_charging = false

func summon() -> void:
	await flash(0.4)
	if spawner == null: return
	for i in summon_count:
		var blob: Enemy = BLOB.instantiate()
		spawner.scale_enemy_for_floor(blob)
		var at: Vector2 = global_position + Vector2.RIGHT.rotated(TAU * i / summon_count) * 28.0
		if spawn_positions != null and room != null:
			at = spawn_positions.get_random_position_in_room(room, [global_position], 24.0)
		spawner.spawn_extra_enemy(blob, at)
#endregion

func enrage() -> void:
	is_enraged = true
	speed_factor = enraged_speedup
	ring_bullets += 4
	DamageNumbers.display_text("ENRAGED", global_position + Vector2(0, -40), Color("#f66"))
	Audio.play(&"boss_intro")
	GameFeel.shake(0.5)
	enraged.emit()

## red pulse as a warning before a move
func flash(duration: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.4, 0.4), duration / 2.0)
	tween.tween_property(sprite, "modulate", Color.WHITE, duration / 2.0)
	await tween.finished

func modify_incoming_damage(amount: float, attack: Attack) -> float:
	if attack.is_splash or !attack.is_inside_tree():
		return amount
	var incoming: Vector2 = attack.get_knockback_direction(global_position)
	if incoming.dot(facing) < -front_arc:
		return amount * front_damage_multiplier
	return amount
