class_name UpgradeManager extends Node2D

@export var spawn_chance: float = 1.0
@export var spawn_stray: float
@export var upgrades: Array[PackedScene]
@export var stats: PlayerStats
@export var player: Player
@export var spawn_positions: SpawnPositions

var is_spawn_enabled: bool = false

var random: RandomNumberGenerator = RandomNumberGenerator.new()

func spawn_upgrade(_position: Vector2):
	if upgrades and is_spawn_enabled:
		if is_spawn():
			var upgrade = roll_upgrade()
			get_parent().add_sibling(upgrade)
			upgrade.global_position = _position
			if upgrade is CritUpgrade:
				upgrade.upgrade_pick_up.connect(stats.update_crit_chance)
			if upgrade is ProjectileUpgrade:
				upgrade.upgrade_pick_up.connect(stats.update_projectile_count)
			if upgrade is AttackDurationUpgrade:
				upgrade.upgrade_pick_up.connect(stats.update_attack_duration)
			if upgrade is AttackDamageUpgrade:
				upgrade.upgrade_pick_up.connect(stats.update_attack_damage)

func is_spawn() -> bool:
	return spawn_chance > random.randf()

func _on_lvl_up() -> void:
	spawn_upgrade(spawn_positions.get_random_spawn_position_centered())

func roll_upgrade() -> Upgrade:
	var upgrade_index = random.randi_range(0, upgrades.size() - 1)
	return upgrades[upgrade_index].instantiate() as Upgrade

func _on_spawn_positions_is_ready() -> void:
	is_spawn_enabled = true
