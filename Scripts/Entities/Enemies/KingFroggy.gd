class_name KingFroggy extends Froggy

## The second act's boss: a giant froggy in a crown. Leaps at you, can't be
## hit in the air, and every landing sends a shockwave ring of bullets out.
## Every few hops it calls in froggies. Below half health it rests less
## and its shockwaves double up.

const FROGGY: PackedScene = preload("res://Scenes/Entities/Enemies/froggy.tscn")

@export var boss_name: String = "KING FROGGY"
@export var shockwave_bullets: int = 10
## calls in froggies after this many hops
@export var summon_every: int = 4
@export var summon_count: int = 2

var health: HealthComponent
var hops: int = 0
var is_enraged: bool = false
## set by the RoomDirector so summons land inside the boss room
var spawner: EnemySpawner
var spawn_positions: SpawnPositions
var room: FloorPlan.Room

signal enraged

func _ready() -> void:
	super()
	# its own one-frame sprite: crown instead of a random hat
	health = $HealthComponent

func _physics_process(delta: float) -> void:
	super(delta)
	if !is_enraged and health.health <= health.MAX_HEALTH * 0.5:
		enrage()

## always leaps at the nearest player, however far
func start_hop() -> void:
	aggro_distance = INF
	super()

func land() -> void:
	super()
	hops += 1
	GameFeel.shake(0.3)
	Audio.play(&"shockwave")
	fire_shockwave(0.0)
	if is_enraged:
		fire_shockwave(PI / shockwave_bullets)
	if hops % summon_every == 0:
		summon()

func fire_shockwave(offset: float) -> void:
	for i in shockwave_bullets:
		var bullet: Attack = attack_scene.instantiate() as Attack
		bullet.rotation = offset + TAU * i / shockwave_bullets
		# placed before it enters the tree so its first wall check starts here
		bullet.position = global_position + Vector2(0, -6)
		get_parent().add_child(bullet)

func summon() -> void:
	if spawner == null: return
	for i in summon_count:
		var froggy: Enemy = FROGGY.instantiate()
		spawner.scale_enemy_for_floor(froggy)
		spawner.make_aggressive(froggy)
		var at: Vector2 = global_position + Vector2.RIGHT.rotated(TAU * i / summon_count) * 24.0
		if spawn_positions != null and room != null:
			at = spawn_positions.get_random_position_in_room(room, [global_position], 24.0)
		spawner.spawn_extra_enemy(froggy, at)

func enrage() -> void:
	is_enraged = true
	rest_time_range *= 0.5
	wind_up_time *= 0.7
	shockwave_bullets += 4
	DamageNumbers.display_text("ENRAGED", global_position + Vector2(0, -40), Color("#f66"))
	Audio.play(&"boss_intro")
	GameFeel.shake(0.5)
	enraged.emit()
