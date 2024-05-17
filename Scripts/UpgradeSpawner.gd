class_name UpgradeManager extends Node2D

@export var spawn_chance: float = 1.0
@export var spawn_stray: float
@export var upgrades: Array[PackedScene]
@export var stats: PlayerStats

var random: RandomNumberGenerator = RandomNumberGenerator.new()

func spawn_upgrade(_position: Vector2):
	if upgrades:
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

func is_spawn() -> bool:
	return spawn_chance > random.randf()

## TODO figure out where to spawn upgrades
func _on_lvl_up() -> void:
	spawn_upgrade(Vector2(30, 30)) # Replace with function body.

func roll_upgrade() -> Upgrade:
	var upgrade_index = random.randi_range(0, upgrades.size() - 1)
	return upgrades[1].instantiate() as Upgrade
