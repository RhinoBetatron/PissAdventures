class_name Enemy extends CharacterBody2D

@export var sprite: Sprite2D
@export var experience: int
@export var score: int
@export var attack_scene: PackedScene

@export var attack_cooldown: float = 1.5
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0
@export var knockback_decay: float = 300.0
@export var max_knockback: float = 80.0

var knockback: Vector2 = Vector2.ZERO
var is_elite: bool = false
var is_attack_on_cooldown: bool

var id: int
## when it appeared, for things that care how new an enemy is
var spawned_msec: int = 0
var is_frozen: bool = false

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.LEFT

const FROZEN_TINT := Color(0.55, 0.8, 1.0)

## when it hurts a player, for things like the vampiric affix
signal dealt_damage(amount: int)
signal _die(experience: int)
signal die_no_args()

func _ready() -> void:
	spawned_msec = Time.get_ticks_msec()
	for child in get_children():
		if child is HitboxComponent:
			child.damaged.connect(_on_damaged)

func _on_damaged(_amount: int, is_critical: bool, attack: Attack) -> void:
	Audio.play(&"crit" if is_critical else &"hit")
	if is_critical:
		GameFeel.shake(0.12)
	if is_instance_valid(attack) and attack.knockback > 0.0:
		apply_knockback(attack.get_knockback_direction(global_position) * attack.knockback)

## seconds since it appeared
func get_age() -> float:
	return (Time.get_ticks_msec() - spawned_msec) / 1000.0

## stops moving and attacking for a moment (Snow Globe). It can still be
## hit, and its contact damage still hurts.
func freeze(duration: float) -> void:
	if is_frozen: return
	is_frozen = true
	set_frozen(true)
	# bound to the enemy so it dies with it; pauses with the game
	var tween: Tween = get_tree().create_tween().bind_node(self).set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	tween.tween_interval(duration)
	tween.tween_callback(set_frozen.bind(false))

func set_frozen(frozen: bool) -> void:
	is_frozen = frozen
	set_process(!frozen)
	set_physics_process(!frozen)
	var state_machine: Node = get_node_or_null("StateMachine")
	if state_machine != null:
		state_machine.process_mode = Node.PROCESS_MODE_DISABLED if frozen else Node.PROCESS_MODE_INHERIT
	if frozen:
		velocity = Vector2.ZERO
	sprite.self_modulate = FROZEN_TINT if frozen else Color.WHITE

## override to change damage before it's applied, e.g. armour
func modify_incoming_damage(amount: float, _attack: Attack) -> float:
	return amount

func apply_knockback(impulse: Vector2) -> void:
	knockback = (knockback + impulse * (1.0 - knockback_resistance)).limit_length(max_knockback)

## use instead of move_and_slide() so hits push the enemy around
func move_with_knockback(delta: float) -> void:
	var base_velocity: Vector2 = velocity
	velocity += knockback
	move_and_slide()
	velocity = base_velocity
	knockback = knockback.move_toward(Vector2.ZERO, knockback_decay * delta)

func spawn_attack(spawn_offset: Vector2 = Vector2.ZERO) -> void:
	var target: Player = PlayerRegistry.get_nearest_player(global_position)
	if target == null: return
	is_attack_on_cooldown = true
	var target_position: Vector2 = target.global_position
	var attack_starting_point = Vector2(global_position.x, global_position.y)
	var exit_angle = (target_position - attack_starting_point).angle()
	var instantiated_attack: Attack = attack_scene.instantiate() as Attack
	instantiated_attack.rotation = exit_angle
	add_child(instantiated_attack)
	Audio.play(&"enemy_shot")
	instantiated_attack.global_position = attack_starting_point + spawn_offset
	await get_tree().create_timer(attack_cooldown).timeout
	is_attack_on_cooldown = false

## the enemy behind an attack (its own projectile or contact damage), or null
static func find_owner(attack: Node) -> Enemy:
	var node: Node = attack
	while node != null and !(node is Enemy):
		node = node.get_parent()
	return node as Enemy

## gone without dying: no XP, no loot (escaped raccoons, faded ghosts)
func vanish() -> void:
	if is_queued_for_deletion(): return
	_on_death()
	die_no_args.emit()
	queue_free()

func die():
	Audio.play(&"enemy_die")
	_on_death()
	_die.emit(experience)
	die_no_args.emit()
	queue_free()
	
func _on_death():
	EnemyStore.enemies.erase(self)
