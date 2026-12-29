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

enum SpriteDirection {
	LEFT,
	RIGHT,
	UP,
	DOWN
}
var sprite_direction: int = SpriteDirection.LEFT

signal _die(experience: int)
signal die_no_args()

func _ready() -> void:
	for child in get_children():
		if child is HitboxComponent:
			child.damaged.connect(_on_damaged)

func _on_damaged(_amount: int, is_critical: bool, attack: Attack) -> void:
	Audio.play(&"crit" if is_critical else &"hit")
	if is_critical:
		GameFeel.shake(0.12)
	if is_instance_valid(attack) and attack.knockback > 0.0:
		apply_knockback(attack.get_knockback_direction(global_position) * attack.knockback)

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

func die():
	Audio.play(&"enemy_die")
	_on_death()
	_die.emit(experience)
	die_no_args.emit()
	queue_free()
	
func _on_death():
	EnemyStore.enemies.erase(self)
