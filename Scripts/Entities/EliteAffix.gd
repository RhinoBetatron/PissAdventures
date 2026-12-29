class_name EliteAffix extends Node

## Turns its parent Enemy into an elite: bigger, tinted, double XP,
## guaranteed coupons, plus one affix.

enum Affix {
	SHIELDED,
	SWIFT,
	REGENERATING,
	SPLITTER,
	## heals by hurting you
	VAMPIRIC,
	## gold: drops three times the coupons
	THRIFTY,
	## comes back as a ghost for a few seconds
	HAUNTED,
}

const COLOR: Dictionary = {
	Affix.SHIELDED: Color(0.55, 0.75, 1.0),
	Affix.SWIFT: Color(1.0, 0.75, 0.35),
	Affix.REGENERATING: Color(0.6, 1.0, 0.55),
	Affix.SPLITTER: Color(0.95, 0.55, 1.0),
	Affix.VAMPIRIC: Color(1.0, 0.35, 0.4),
	Affix.THRIFTY: Color(1.0, 0.9, 0.3),
	Affix.HAUNTED: Color(0.75, 0.75, 0.9),
}

const THRIFTY_COUPON_MULTIPLIER: int = 3

@export var affix: Affix = Affix.SHIELDED
@export var shield_fraction: float = 0.5
@export var swift_multiplier: float = 1.6
## fraction of max health regenerated per second
@export var regeneration_rate: float = 0.04
@export var split_count: int = 2
@export var split_health_fraction: float = 0.35
## health healed per point of damage dealt
@export var vampire_heal: float = 3.0
## the ghost's share of the elite's health, and how long it lasts
@export var ghost_health_fraction: float = 0.4
@export var ghost_time: float = 5.0

var spawner: EnemySpawner
var enemy: Enemy
var health: HealthComponent
var hitbox: HitboxComponent

static func has_affix(target: Enemy, which: Affix) -> bool:
	for child in target.get_children():
		if child is EliteAffix and child.affix == which:
			return true
	return false

static func random_affix() -> Affix:
	return Affix.values().pick_random()

func _ready() -> void:
	enemy = get_parent() as Enemy
	for child in enemy.get_children():
		if child is HealthComponent:
			health = child
		elif child is HitboxComponent:
			hitbox = child
	enemy.is_elite = true
	enemy.scale *= 1.25
	enemy.experience *= 2
	enemy.sprite.self_modulate = COLOR[affix]
	match affix:
		Affix.SHIELDED:
			hitbox.shield = health.MAX_HEALTH * shield_fraction
		Affix.SWIFT:
			var state_machine: Node = enemy.get_node_or_null("StateMachine")
			if state_machine != null:
				for state in state_machine.get_children():
					if "move_speed" in state:
						state.move_speed *= swift_multiplier
			if "hop_distance" in enemy:
				enemy.hop_distance *= swift_multiplier
		Affix.SPLITTER:
			enemy._die.connect(split)
		Affix.VAMPIRIC:
			enemy.dealt_damage.connect(func(amount: int): health.heal(amount * vampire_heal))
		Affix.HAUNTED:
			enemy._die.connect(haunt)

func _physics_process(delta: float) -> void:
	if affix == Affix.REGENERATING and health.health > 0:
		health.heal(health.MAX_HEALTH * regeneration_rate * delta)

## spawns smaller, non-elite copies when the enemy dies
func split(_experience: int) -> void:
	var scene: PackedScene = load(enemy.scene_file_path)
	for i in split_count:
		var child: Enemy = scene.instantiate()
		child.scale = Vector2.ONE * 0.75
		child.experience = maxi(enemy.experience / 4, 1)
		child.score = 0
		for node in child.get_children():
			if node is HealthComponent:
				node.MAX_HEALTH = maxi(roundi(health.MAX_HEALTH * split_health_fraction), 1)
		var offset := Vector2(8.0 if i % 2 == 0 else -8.0, randf_range(-4.0, 4.0))
		if spawner != null:
			spawner.spawn_extra_enemy.call_deferred(child, enemy.global_position + offset)
		else:
			child.queue_free()

## the elite's ghost: half see-through, weaker, gives nothing and fades
## away after ghost_time
func haunt(_experience: int) -> void:
	if spawner == null: return
	var ghost: Enemy = load(enemy.scene_file_path).instantiate()
	ghost.experience = 0
	ghost.score = 0
	ghost.modulate = Color(0.8, 0.8, 1.0, 0.5)
	for node in ghost.get_children():
		if node is HealthComponent:
			node.MAX_HEALTH = maxi(roundi(health.MAX_HEALTH * ghost_health_fraction), 1)
	spawner.spawn_extra_enemy.call_deferred(ghost, enemy.global_position)
	# this affix dies with the elite, so nothing below may refer to it
	var lifetime: float = ghost_time
	ghost.tree_entered.connect(func():
		var fade: Tween = ghost.create_tween()
		fade.tween_interval(lifetime)
		fade.tween_callback(ghost.vanish), CONNECT_ONE_SHOT)
