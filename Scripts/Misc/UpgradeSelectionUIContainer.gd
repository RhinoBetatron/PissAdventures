class_name UpgradeSelectionUIContainer extends ColorRect

@export var sprite: Sprite2D
@export var upgrade_name: RichTextLabel
@export var description: RichTextLabel
@export var button: Button
@export var stats: PlayerStats

var data: UpgradeData

signal button_pressed

func _ready() -> void:
	button.pressed.connect(apply_upgrade)

func apply_upgrade() -> void:
	button_pressed.emit()
	match data.type:
		UpgradeData.UpgradeType.MoveSpeed:
			stats.update_move_speed(data.amount)
		UpgradeData.UpgradeType.AttackDuration:
			stats.update_attack_duration(data.amount)
		UpgradeData.UpgradeType.AttackDamage:
			stats.update_attack_damage(data.amount)
		UpgradeData.UpgradeType.CritChance:
			stats.update_crit_chance(data.amount)
		UpgradeData.UpgradeType.ProjectileCount:
			stats.update_projectile_count(data.amount)
		UpgradeData.UpgradeType.PierceCount:
			stats.update_pierce_count(data.amount)
		UpgradeData.UpgradeType.Ricochet:
			stats.update_ricochet_count(data.amount)
		UpgradeData.UpgradeType.Homing:
			stats.update_homing(data.amount)
	
func _on_upgrade_canvas_on_pause() -> void:
	data = UpgradeStore.get_random_upgrade()
	sprite.texture = data.texture
	description.clear()
	description.add_text(data.description)
	upgrade_name.clear()
	upgrade_name.add_text(data.name)
