class_name UpgradeManager extends Node2D

@export var spawn_chance: float = 1.0
@export var upgrades: Array[PackedScene]
@export var stats: PlayerStats

var random: RandomNumberGenerator = RandomNumberGenerator.new()

func spawn_upgrade(position: Vector2):
	if upgrades:
		if is_spawn():
			print("spawn_upgrade")
			var upgrade: CritUpgrade = upgrades[0].instantiate() as CritUpgrade
			get_parent().add_sibling(upgrade)
			upgrade.global_position = position
			upgrade.upgrade_pick_up.connect(stats.update_crit_chance)

func is_spawn() -> bool:
	return spawn_chance > random.randf()

func _on_lvl_up() -> void:
	spawn_upgrade(Vector2(30.0, 30.0)) # Replace with function body.
